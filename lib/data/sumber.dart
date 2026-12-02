// Sumber pesan untuk tampilan cermin: broker MQTT atau simulasi di dalam aplikasi.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../kontrak/kontrak.dart';

class PesanMasuk {
  const PesanMasuk(this.topik, this.payload);
  final String topik;
  final String payload;
}

abstract class SumberPesan {
  Stream<PesanMasuk> get pesan;

  /// Status sambungan untuk lencana di layar.
  Stream<bool> get tersambung;

  /// Simulasi menandai setiap layar dengan lencana Simulasi.
  bool get simulasi;

  String get sessionId;

  Future<void> mulai();
  void kirim(String topik, String payload);
  Future<void> tutup();
}

/// Meniru layanan inferensi, gestur, suara, dan cuaca tanpa broker. Semua pesan yang
/// dibuatnya membawa simulated true atau source simulasi agar tidak tertukar dengan data nyata.
class SumberSimulasi implements SumberPesan {
  SumberSimulasi({Random? acak, this.jedaHasil = const Duration(seconds: 6)})
      : _acak = acak ?? Random(7);

  final Random _acak;
  final Duration jedaHasil;
  final _pesan = StreamController<PesanMasuk>.broadcast();
  final _status = StreamController<bool>.broadcast();
  final List<Timer> _timer = [];
  int _seq = 0;

  @override
  final String sessionId = 'simulasi_ui';

  @override
  bool get simulasi => true;

  @override
  Stream<PesanMasuk> get pesan => _pesan.stream;

  @override
  Stream<bool> get tersambung => _status.stream;

  void _terbit(String topik, Map<String, Object?> isi, {String versi = versiKontrak}) {
    if (!_pesan.isClosed) _pesan.add(PesanMasuk(topik, _bungkus(sessionId, isi, versi: versi)));
  }

  @override
  Future<void> mulai() async {
    _status.add(true);
    _terbit(Topik.cuaca, {
      'temperature_c': 30.5,
      'humidity_pct': 71,
      'weather_code': 1101,
      'condition': 'Berawan sebagian',
      'observed_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      'source': 'simulasi',
      'stale': false,
    });
  }

  @override
  void kirim(String topik, String payload) {
    final isi = jsonDecode(payload) as Map<String, Object?>;
    if (topik == Topik.perintahUi) {
      if (isi['command'] == 'start_session') _mulaiUkur();
    } else if (topik == Topik.permintaanSuara && isi['action'] == 'listen') {
      _timer.add(Timer(const Duration(milliseconds: 800), () {
        _terbit(Topik.niatSuara, {'intent': 'lihat_hasil', 'score': 1.0, 'source': 'simulasi'});
      }));
    }
  }

  void _mulaiUkur() {
    var detik = 0;
    _timer.add(Timer.periodic(const Duration(seconds: 1), (t) {
      detik++;
      final wajah = detik != 3; // satu detik tanpa wajah agar lencana terlihat berubah
      _terbit(Topik.kualitasSinyal, {
        'face_detected': wajah,
        'snr_db': wajah ? 4.0 + _acak.nextDouble() * 3 : 0.0,
      });
      if (detik * 1000 >= jedaHasil.inMilliseconds) {
        t.cancel();
        // Field stres mengikuti usulan kontrak 2.2.0 (ADR-18); angka hanya contoh tampilan.
        _terbit(
          Topik.hasil,
          {
            'mood_id': 3,
            'mood_label': 'Rileks',
            'decision_margin': 0.6,
            'valence': 0.4,
            'arousal': -0.3,
            'heart_rate_bpm': 70 + _acak.nextInt(10).toDouble(),
            'hrv_ms': 40 + _acak.nextInt(20).toDouble(),
            'physio_used': true,
            'simulated': true,
            'stress_level': 0,
            'stress_label': 'Normal',
            'stress_probability': 0.72,
          },
          versi: versiKontrakUsulan,
        );
      }
    }));
  }

  /// Satu peristiwa gestur sintetis; dipakai uji dan tombol pintas mode simulasi.
  void gestur(String jenis, {double? x, double? y}) {
    _terbit(Topik.gestur, {
      'seq': _seq++,
      'gesture': jenis,
      'x': x,
      'y': y,
      'score': 0.9,
    });
  }

  @override
  Future<void> tutup() async {
    for (final t in _timer) {
      t.cancel();
    }
    await _pesan.close();
    await _status.close();
  }
}

String _bungkus(String sessionId, Map<String, Object?> isi, {String versi = versiKontrak}) =>
    jsonEncode({
      'schema_version': versi,
      'session_id': sessionId,
      ...isi,
      'ts': DateTime.now().toUtc().millisecondsSinceEpoch,
    });
