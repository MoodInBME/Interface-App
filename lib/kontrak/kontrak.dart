// Model pesan kontrak IPC 2.x (MoodIn-master/docs/ipc-contract.md).
//
// Semua pembaca toleran terhadap field tak dikenal (aturan 4.5 kontrak) dan menolak
// versi mayor selain 2, karena versi mayor berbeda berarti arti field berubah.

import 'dart:convert';

/// Kontrak 2.2.0 (ADR-18 diterima 14 Des 2026): semua topik memakai satu versi. Field
/// tingkat stres dan gerbang mutu di inference/result bersifat opsional, sehingga pesan
/// 2.1.0 lama tetap terbaca.
const versiKontrak = '2.2.0';

abstract final class Topik {
  static const presence = 'moodin/presence';
  static const kualitasSinyal = 'moodin/signal/quality';
  static const hasil = 'moodin/inference/result';
  static const perintahUi = 'moodin/ui/command';
  static const gestur = 'moodin/gesture/event';
  static const permintaanSuara = 'moodin/voice/request';
  static const niatSuara = 'moodin/voice/event';
  static const cuaca = 'moodin/weather/current';

  static const dilanggan = [presence, kualitasSinyal, hasil, gestur, niatSuara, cuaca];
}

class PesanTidakSah implements Exception {
  PesanTidakSah(this.alasan);
  final String alasan;
  @override
  String toString() => 'Pesan tidak sah: $alasan';
}

Map<String, Object?> _baca(String payload) {
  final Object? d;
  try {
    d = jsonDecode(payload);
  } on FormatException catch (e) {
    throw PesanTidakSah('bukan JSON (${e.message})');
  }
  if (d is! Map<String, Object?>) throw PesanTidakSah('bukan objek JSON');
  final versi = d['schema_version'];
  if (versi is! String || versi.split('.').first != '2') {
    throw PesanTidakSah('schema_version $versi bukan 2.x');
  }
  if (d['session_id'] is! String) throw PesanTidakSah('session_id kosong');
  if (d['ts'] is! int) throw PesanTidakSah('ts harus integer milidetik');
  return d;
}

double? _angka(Object? v) => v is num ? v.toDouble() : null;

String _wajibTeks(Map<String, Object?> d, String kunci) {
  final v = d[kunci];
  if (v is! String || v.isEmpty) throw PesanTidakSah('$kunci kosong');
  return v;
}

class HasilInferensi {
  HasilInferensi({
    required this.sessionId,
    required this.moodId,
    required this.moodLabel,
    required this.valence,
    required this.arousal,
    required this.heartRateBpm,
    required this.hrvMs,
    required this.physioUsed,
    required this.simulated,
    required this.ts,
    this.decisionMargin = 0,
    this.stressLevel,
    this.stressLabel,
    this.stressProbability,
    this.qualityPassed,
    this.faceTrackedRatio,
    this.pulseSnrDb,
  });

  factory HasilInferensi.dariJson(String payload) {
    final d = _baca(payload);
    final id = d['mood_id'];
    if (id is! int || id < 0 || id > 4) throw PesanTidakSah('mood_id di luar 0..4');
    return HasilInferensi(
      sessionId: d['session_id']! as String,
      moodId: id,
      moodLabel: _wajibTeks(d, 'mood_label'),
      valence: _angka(d['valence']) ?? 0,
      arousal: _angka(d['arousal']) ?? 0,
      heartRateBpm: _angka(d['heart_rate_bpm']),
      hrvMs: _angka(d['hrv_ms']),
      physioUsed: d['physio_used'] == true,
      simulated: d['simulated'] == true,
      ts: d['ts']! as int,
      decisionMargin: _angka(d['decision_margin']) ?? 0,
      stressLevel: _tingkatStres(d['stress_level']),
      stressLabel: d['stress_label'] is String ? d['stress_label']! as String : null,
      stressProbability: _peluang(d['stress_probability']),
      qualityPassed: d['quality_passed'] is bool ? d['quality_passed']! as bool : null,
      faceTrackedRatio: _angka(d['face_tracked_ratio']),
      pulseSnrDb: _angka(d['pulse_snr_db']),
    );
  }

  final String sessionId;
  final int moodId;
  final String moodLabel;
  final double valence;
  final double arousal;
  final double? heartRateBpm;
  final double? hrvMs;
  final bool physioUsed;
  final bool simulated;
  final int ts;

  /// Jarak ke batas kategori mood (heuristik 0..1, kontrak 3.3). Bukan peluang, jadi tidak
  /// boleh tampil sebagai persen.
  final double decisionMargin;

  /// Kontrak 2.2.0: 0 Normal, 1 Stres Ringan, 2 Stres Akut (nama kelas menunggu KK-KELAS).
  /// null = jalur stres belum memberi hasil.
  final int? stressLevel;
  final String? stressLabel;

  /// Kontrak 2.2.0: peluang terkalibrasi untuk kelas stres terpilih, boleh tampil sebagai
  /// persen. Berbeda dengan decision_margin, yang menurut kontrak bukan peluang.
  final double? stressProbability;

  /// Kontrak 2.2.0: gerbang mutu sesi. false = data belum cukup; kategori mood tidak boleh
  /// ditampilkan. null = pesan 2.1.0 tanpa gerbang (dianggap lulus, seperti sebelumnya).
  final bool? qualityPassed;
  final double? faceTrackedRatio;
  final double? pulseSnrDb;

  bool get dataCukup => qualityPassed != false;
}

int? _tingkatStres(Object? v) {
  if (v == null) return null;
  if (v is! int || v < 0 || v > 2) throw PesanTidakSah('stress_level di luar 0..2');
  return v;
}

double? _peluang(Object? v) {
  final p = _angka(v);
  if (p == null) return null;
  if (p < 0 || p > 1) throw PesanTidakSah('stress_probability di luar 0..1');
  return p;
}

class KualitasSinyal {
  KualitasSinyal({required this.wajah, required this.layak, required this.snrDb});

  // Mesin inferensi saat ini mengirim snr_db, kontrak 3.2 menyebut rppg_snr_db dan
  // signal_ok; keduanya dibaca sampai bagian 3.2 diselaraskan.
  factory KualitasSinyal.dariJson(String payload) {
    final d = _baca(payload);
    final wajah = d['face_detected'] == true;
    final snr = _angka(d['rppg_snr_db']) ?? _angka(d['snr_db']);
    final ok = d['signal_ok'];
    return KualitasSinyal(
      wajah: wajah,
      snrDb: snr,
      layak: ok is bool ? ok : (wajah && snr != null && snr >= ambangSnrDb),
    );
  }

  // Sama dengan gerbang mutu layanan inferensi (min_snr_db -3 dB, ISU-140); ambang lama 3 dB
  // membuat badge "sinyal buruk" hampir selalu menyala di Jetson 13 Des (SNR -2,5 sampai 1 dB).
  static const ambangSnrDb = -3.0;
  final bool wajah;
  final bool layak;
  final double? snrDb;
}

enum JenisGestur { pointer, select, back, handLost }

class PeristiwaGestur {
  PeristiwaGestur({
    required this.sessionId,
    required this.seq,
    required this.jenis,
    required this.x,
    required this.y,
  });

  factory PeristiwaGestur.dariJson(String payload) {
    final d = _baca(payload);
    final seq = d['seq'];
    if (seq is! int || seq < 0) throw PesanTidakSah('seq harus integer >= 0');
    final jenis = switch (d['gesture']) {
      'pointer' => JenisGestur.pointer,
      'select' => JenisGestur.select,
      'back' => JenisGestur.back,
      'hand_lost' => JenisGestur.handLost,
      final g => throw PesanTidakSah('gesture $g tidak dikenal'),
    };
    final x = _angka(d['x']);
    final y = _angka(d['y']);
    final perluPosisi = jenis == JenisGestur.pointer || jenis == JenisGestur.select;
    if (perluPosisi && (x == null || y == null || x < 0 || x > 1 || y < 0 || y > 1)) {
      throw PesanTidakSah('x dan y harus di [0, 1] untuk ${d['gesture']}');
    }
    return PeristiwaGestur(
      sessionId: d['session_id']! as String,
      seq: seq,
      jenis: jenis,
      x: x,
      y: y,
    );
  }

  final String sessionId;
  final int seq;
  final JenisGestur jenis;
  final double? x;
  final double? y;
}

enum NiatSuara { mulaiSesi, lihatHasil, kembali, cuaca, latihanNapas, tidakDikenal }

class PeristiwaSuara {
  PeristiwaSuara({required this.niat, required this.simulasi});

  factory PeristiwaSuara.dariJson(String payload) {
    final d = _baca(payload);
    final niat = switch (d['intent']) {
      'mulai_sesi' => NiatSuara.mulaiSesi,
      'lihat_hasil' => NiatSuara.lihatHasil,
      'kembali' => NiatSuara.kembali,
      'cuaca' => NiatSuara.cuaca,
      'latihan_napas' => NiatSuara.latihanNapas,
      'tidak_dikenal' => NiatSuara.tidakDikenal,
      final n => throw PesanTidakSah('intent $n tidak dikenal'),
    };
    return PeristiwaSuara(niat: niat, simulasi: d['source'] == 'simulasi');
  }

  final NiatSuara niat;
  final bool simulasi;
}

class Cuaca {
  Cuaca({
    required this.suhuC,
    required this.kelembapan,
    required this.kondisi,
    required this.simulasi,
    required this.basi,
  });

  factory Cuaca.dariJson(String payload) {
    final d = _baca(payload);
    return Cuaca(
      suhuC: _angka(d['temperature_c']),
      kelembapan: _angka(d['humidity_pct']),
      kondisi: _wajibTeks(d, 'condition'),
      simulasi: d['source'] == 'simulasi',
      basi: d['stale'] == true,
    );
  }

  final double? suhuC;
  final double? kelembapan;
  final String kondisi;
  final bool simulasi;
  final bool basi;
}

String _pesanKeluar(String sessionId, Map<String, Object?> isi) => jsonEncode({
      'schema_version': versiKontrak,
      'session_id': sessionId,
      ...isi,
      'ts': DateTime.now().toUtc().millisecondsSinceEpoch,
    });

String perintahUi(String sessionId, String perintah, [Map<String, Object?> params = const {}]) =>
    _pesanKeluar(sessionId, {'command': perintah, 'params': params});

String permintaanDengar(String sessionId, {double detik = 4}) =>
    _pesanKeluar(sessionId, {'action': 'listen', 'text': null, 'listen_s': detik});

String permintaanUcap(String sessionId, String teks) =>
    _pesanKeluar(sessionId, {'action': 'say', 'text': teks, 'listen_s': 4.0});
