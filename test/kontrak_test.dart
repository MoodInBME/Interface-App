import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodin_cermin/kontrak/kontrak.dart';

String pesan(Map<String, Object?> isi, {String versi = '2.1.0'}) => jsonEncode({
      'schema_version': versi,
      'session_id': 's1',
      'ts': 1796094000000,
      ...isi,
    });

void main() {
  test('hasil inferensi dibaca dan field tak dikenal diabaikan', () {
    final h = HasilInferensi.dariJson(pesan({
      'mood_id': 3,
      'mood_label': 'Rileks',
      'decision_margin': 0.62,
      'valence': 0.42,
      'arousal': -0.35,
      'heart_rate_bpm': 72.5,
      'hrv_ms': null,
      'physio_used': true,
      'simulated': true,
      'field_baru': 'abaikan',
    }));
    expect(h.moodLabel, 'Rileks');
    expect(h.hrvMs, isNull);
    expect(h.simulated, isTrue);
  });

  test('versi mayor selain 2 dan JSON rusak ditolak', () {
    expect(() => HasilInferensi.dariJson(pesan({'mood_id': 1, 'mood_label': 'Cemas'}, versi: '1.0.0')),
        throwsA(isA<PesanTidakSah>()));
    expect(() => Cuaca.dariJson('{bukan json'), throwsA(isA<PesanTidakSah>()));
    expect(() => HasilInferensi.dariJson(pesan({'mood_id': 7, 'mood_label': 'X'})),
        throwsA(isA<PesanTidakSah>()));
  });

  test('kualitas sinyal membaca dua bentuk field', () {
    final lama = KualitasSinyal.dariJson(pesan({'face_detected': true, 'snr_db': 4.2}));
    expect(lama.layak, isTrue);
    final kontrak = KualitasSinyal.dariJson(
        pesan({'face_detected': true, 'rppg_snr_db': 6.0, 'signal_ok': false}));
    expect(kontrak.layak, isFalse);
    expect(KualitasSinyal.dariJson(pesan({'face_detected': false, 'snr_db': 9.0})).layak, isFalse);
  });

  test('ambang SNR -3 dB sama dengan gerbang mutu layanan inferensi', () {
    expect(KualitasSinyal.ambangSnrDb, -3.0);
    expect(KualitasSinyal.dariJson(pesan({'face_detected': true, 'snr_db': -2.5})).layak, isTrue);
    expect(KualitasSinyal.dariJson(pesan({'face_detected': true, 'snr_db': -3.5})).layak, isFalse);
  });

  test('versi kontrak tunggal 2.2.0, pesan 2.1.0 lama tetap terbaca', () {
    expect(versiKontrak, '2.2.0');
    expect(KualitasSinyal.dariJson(pesan({'face_detected': true, 'snr_db': 1.0}, versi: '2.1.0')).layak, isTrue);
  });

  test('gestur memeriksa posisi sesuai jenis', () {
    final g = PeristiwaGestur.dariJson(
        pesan({'seq': 5, 'gesture': 'select', 'x': 0.4, 'y': 0.6, 'score': 0.9}));
    expect(g.jenis, JenisGestur.select);
    expect(PeristiwaGestur.dariJson(pesan({'seq': 6, 'gesture': 'back', 'x': null, 'y': null})).jenis,
        JenisGestur.back);
    expect(() => PeristiwaGestur.dariJson(pesan({'seq': 1, 'gesture': 'pointer', 'x': 1.4, 'y': 0.1})),
        throwsA(isA<PesanTidakSah>()));
    expect(() => PeristiwaGestur.dariJson(pesan({'seq': 1, 'gesture': 'zoom', 'x': 0.1, 'y': 0.1})),
        throwsA(isA<PesanTidakSah>()));
  });

  test('suara dan cuaca menandai simulasi', () {
    expect(PeristiwaSuara.dariJson(pesan({'intent': 'cuaca', 'score': 1, 'source': 'simulasi'})).simulasi,
        isTrue);
    final c = Cuaca.dariJson(pesan({
      'temperature_c': 30.5,
      'humidity_pct': 71,
      'weather_code': 1101,
      'condition': 'Berawan sebagian',
      'observed_at': 1,
      'source': 'tomorrow.io',
      'stale': true,
    }));
    expect(c.simulasi, isFalse);
    expect(c.basi, isTrue);
  });

  test('pesan keluar memuat field wajib kontrak', () {
    final d = jsonDecode(perintahUi('ui_1', 'start_session')) as Map<String, Object?>;
    expect(d['schema_version'], versiKontrak);
    expect(d['session_id'], 'ui_1');
    expect(d['ts'], isA<int>());
    final u = jsonDecode(permintaanUcap('ui_1', 'Halo')) as Map<String, Object?>;
    expect(u['action'], 'say');
  });
}
