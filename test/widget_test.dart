import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodin_cermin/data/sumber.dart';
import 'package:moodin_cermin/kontrak/kontrak.dart';
import 'package:moodin_cermin/status/status_cermin.dart';
import 'package:moodin_cermin/ui/cermin.dart';
import 'package:moodin_cermin/ui/tema.dart';

/// Sumber palsu: pesan dimasukkan uji, pesan keluar dicatat.
class SumberUji implements SumberPesan {
  final masuk = StreamController<PesanMasuk>.broadcast();
  final status = StreamController<bool>.broadcast();
  final keluar = <(String, Map<String, Object?>)>[];

  @override
  Stream<PesanMasuk> get pesan => masuk.stream;
  @override
  Stream<bool> get tersambung => status.stream;
  @override
  bool get simulasi => false;
  @override
  String get sessionId => 'ui_uji';
  @override
  Future<void> mulai() async {}
  @override
  void kirim(String topik, String payload) =>
      keluar.add((topik, jsonDecode(payload) as Map<String, Object?>));
  @override
  Future<void> tutup() async {}

  List<String> perintah() =>
      [for (final (t, d) in keluar) if (t == Topik.perintahUi) d['command']! as String];
}

String pesan(Map<String, Object?> isi, {String sesi = 's1'}) =>
    jsonEncode({'schema_version': '2.1.0', 'session_id': sesi, 'ts': 1, ...isi});

PesanMasuk gestur(int seq, String jenis, [double? x, double? y, String sesi = 'g1']) => PesanMasuk(
    Topik.gestur, pesan({'seq': seq, 'gesture': jenis, 'x': x, 'y': y, 'score': 0.9}, sesi: sesi));

Future<(SumberUji, StatusCermin)> pasang(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1280));
  final sumber = SumberUji();
  // Uji lama dimulai dari beranda dan langsung ke hasil; standby dan SAM diuji terpisah.
  final status = StatusCermin(sumber, layarAwal: Layar.beranda, tanyaSam: false)..mulaiDengar();
  await tester.pumpWidget(AplikasiCermin(status: status));
  return (sumber, status);
}

/// Posisi tengah widget dalam koordinat [0, 1] kanvas cermin (kanvas diskalakan ke layar).
Offset posisiNormal(WidgetTester tester, Finder f) {
  final c = tester.getCenter(f);
  final k = tester.getRect(find.byKey(kunciKanvas));
  return Offset((c.dx - k.left) / k.width, (c.dy - k.top) / k.height);
}

void main() {
  testWidgets('beranda tanpa layar foto, broker terputus terlihat', (tester) async {
    final (sumber, _) = await pasang(tester);
    expect(find.text('Mulai pemeriksaan'), findsOneWidget);
    expect(find.text('Broker terputus'), findsOneWidget);
    expect(find.textContaining('Foto'), findsNothing);
    sumber.status.add(true);
    await tester.pump();
    expect(find.text('Broker terputus'), findsNothing);
  });

  testWidgets('cubit di atas tombol memulai sesi; seq lama dibuang', (tester) async {
    final (sumber, status) = await pasang(tester);
    final p = posisiNormal(tester, find.text('Mulai pemeriksaan'));
    status.terima(gestur(3, 'pointer', p.dx, p.dy));
    await tester.pump();
    expect(status.kursor, isNotNull);
    status.terima(gestur(2, 'select', p.dx, p.dy)); // seq turun: dibuang
    await tester.pump();
    expect(status.layar, Layar.beranda);
    status.terima(gestur(4, 'select', p.dx, p.dy));
    await tester.pump();
    expect(status.layar, Layar.ukur);
    expect(sumber.perintah(), ['start_session']);
    expect(find.text('Menunggu sinyal'), findsOneWidget);
  });

  testWidgets('lencana sinyal, hasil, dan simulasi', (tester) async {
    final (sumber, status) = await pasang(tester);
    status.mulaiSesi();
    await tester.pump();
    status.terima(PesanMasuk(Topik.kualitasSinyal, pesan({'face_detected': true, 'snr_db': 5.0})));
    await tester.pump();
    expect(find.text('Sinyal baik'), findsOneWidget);
    status.terima(PesanMasuk(Topik.kualitasSinyal, pesan({'face_detected': false, 'snr_db': 0.0})));
    await tester.pump();
    expect(find.text('Sinyal buruk'), findsOneWidget);
    status.terima(PesanMasuk(
        Topik.hasil,
        pesan({
          'mood_id': 3,
          'mood_label': 'Rileks',
          'decision_margin': 0.6,
          'valence': 0.4,
          'arousal': -0.3,
          'heart_rate_bpm': 72.4,
          'hrv_ms': null,
          'physio_used': true,
          'simulated': true,
        })));
    await tester.pump();
    expect(find.text('Rileks'), findsOneWidget);
    expect(find.text('72 bpm'), findsOneWidget);
    expect(find.text('tidak tersedia'), findsOneWidget);
    // Pita atas dan lencana sumber di kartu hasil sama-sama menandai simulasi.
    expect(find.text('Data simulasi'), findsNWidgets(2));
    expect(find.textContaining('%'), findsNothing); // decision_margin tidak tampil sebagai persen
    expect(sumber.perintah(), ['start_session', 'show_result']);
  });

  testWidgets('sinyal terputus setelah 5 detik tanpa pesan', (tester) async {
    var sekarang = DateTime(2026, 12, 1, 10);
    await tester.binding.setSurfaceSize(const Size(800, 1280));
    final sumber = SumberUji();
    final status = StatusCermin(sumber, jam: () => sekarang)..mulaiDengar();
    await tester.pumpWidget(AplikasiCermin(status: status));
    status.mulaiSesi();
    status.terima(PesanMasuk(Topik.kualitasSinyal, pesan({'face_detected': true, 'snr_db': 5.0})));
    expect(status.statusSinyal, StatusSinyal.baik);
    sekarang = sekarang.add(const Duration(seconds: 6));
    expect(status.statusSinyal, StatusSinyal.terputus);
  });

  test('wajah ada tanpa SNR = menunggu, SNR rendah = lemah, tanpa wajah = kurang', () {
    final status = StatusCermin(SumberUji(), jam: () => DateTime(2026, 12, 14, 9));
    status.terima(PesanMasuk(Topik.kualitasSinyal, pesan({'face_detected': true, 'snr_db': null})));
    expect(status.statusSinyal, StatusSinyal.menunggu);
    status.terima(PesanMasuk(Topik.kualitasSinyal, pesan({'face_detected': true, 'snr_db': -6.0})));
    expect(status.statusSinyal, StatusSinyal.lemah);
    status.terima(PesanMasuk(Topik.kualitasSinyal, pesan({'face_detected': false, 'snr_db': null})));
    expect(status.statusSinyal, StatusSinyal.kurang);
  });

  testWidgets('niat suara dan gestur kembali', (tester) async {
    final (sumber, status) = await pasang(tester);
    await tester.tap(find.text('Perintah suara'));
    expect(sumber.keluar.last.$1, Topik.permintaanSuara);
    status.terima(PesanMasuk(Topik.niatSuara, pesan({'intent': 'latihan_napas', 'score': 1, 'source': 'google'})));
    await tester.pump();
    expect(find.text('Latihan napas'), findsOneWidget);
    status.terima(gestur(0, 'back', null, null, 'g2'));
    await tester.pump();
    expect(status.layar, Layar.beranda);
    status.terima(PesanMasuk(
        Topik.cuaca,
        pesan({
          'temperature_c': 30.5,
          'humidity_pct': 71,
          'weather_code': 1101,
          'condition': 'Berawan sebagian',
          'observed_at': 1,
          'source': 'tomorrow.io',
          'stale': true,
        })));
    await tester.pump();
    expect(find.textContaining('Berawan sebagian'), findsOneWidget);
    expect(find.textContaining('data lama'), findsOneWidget);
    status.terima(PesanMasuk(Topik.gestur, '{rusak'));
    expect(status.pesanDitolak, 1);
  });

  testWidgets('simulasi dalam aplikasi menghasilkan hasil bertanda simulasi', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1280));
    final sumber = SumberSimulasi(jedaHasil: const Duration(seconds: 2));
    final status = StatusCermin(sumber, layarAwal: Layar.beranda, tanyaSam: false)..mulaiDengar();
    await tester.pumpWidget(AplikasiCermin(status: status));
    await sumber.mulai();
    await tester.pump();
    expect(find.text('Data simulasi'), findsOneWidget);
    await tester.tap(find.text('Mulai pemeriksaan'));
    await tester.pump(const Duration(seconds: 3));
    expect(status.layar, Layar.hasil);
    expect(status.hasil!.simulated, isTrue);
    await sumber.tutup();
  });

  testWidgets('target pilih minimal 96 px di kanvas', (tester) async {
    final (_, status) = await pasang(tester);
    final skala = tester.getSize(find.byKey(kunciKanvas)).height / Kanvas.tinggi;
    void periksa() {
      for (final f in [find.byType(FilledButton), find.byType(OutlinedButton)]) {
        for (final e in f.evaluate()) {
          final ukuran = tester.getSize(find.byWidget(e.widget)) / skala;
          expect(ukuran.shortestSide, greaterThanOrEqualTo(targetMinimal), reason: '$ukuran');
        }
      }
    }

    periksa();
    status.mulaiSesi();
    await tester.pump();
    periksa();
  });

  testWidgets('kartu hasil: mood, tingkat stres, keyakinan (usulan 2.2.0)', (tester) async {
    final (_, status) = await pasang(tester);
    status.mulaiSesi();
    status.terima(PesanMasuk(
        Topik.hasil,
        jsonEncode({
          'schema_version': '2.2.0',
          'session_id': 's1',
          'ts': 1,
          'mood_id': 3,
          'mood_label': 'Rileks',
          'decision_margin': 0.6,
          'valence': 0.4,
          'arousal': -0.3,
          'heart_rate_bpm': 72.0,
          'hrv_ms': 54.0,
          'physio_used': true,
          'simulated': true,
          'stress_level': 0,
          'stress_label': 'Normal',
          'stress_probability': 0.72,
        })));
    await tester.pump();
    expect(find.text('Rileks'), findsOneWidget);
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('72%'), findsOneWidget);
    expect(find.text('RMSSD'), findsOneWidget);
    expect(find.text('54 ms'), findsOneWidget);
    // Tanpa field stres (kontrak 2.1.0) kartu tetap tampil dan menulis belum tersedia.
    status.terima(PesanMasuk(Topik.hasil, pesan({'mood_id': 4, 'mood_label': 'Netral', 'decision_margin': 0.3})));
    await tester.pump();
    expect(find.text('belum tersedia'), findsNWidgets(2));
    expect(() => HasilInferensi.dariJson(pesan({'mood_id': 0, 'mood_label': 'Ceria', 'stress_probability': 1.2})),
        throwsA(isA<PesanTidakSah>()));
  });
  testWidgets('kartu hasil model nyata vs simulasi', (tester) async {
    final (_, status) = await pasang(tester);
    status.mulaiSesi();
    status.terima(PesanMasuk(
        Topik.hasil,
        pesan({
          'mood_id': 0,
          'mood_label': 'Ceria',
          'decision_margin': 0.7,
          'valence': 0.5,
          'arousal': 0.4,
          'heart_rate_bpm': 80.0,
          'physio_used': true,
          'simulated': false,
        })));
    await tester.pump();
    expect(find.text('Model nyata'), findsOneWidget);
    expect(find.text('Data simulasi'), findsNothing);
    expect(find.text('Ceria'), findsOneWidget);
  });

  testWidgets('gerbang mutu gagal: data belum cukup, ulangi lewat gestur', (tester) async {
    final (sumber, status) = await pasang(tester);
    status.mulaiSesi();
    status.terima(PesanMasuk(
        Topik.hasil,
        jsonEncode({
          'schema_version': '2.2.0',
          'session_id': 's1',
          'ts': 1,
          'mood_id': 4,
          'mood_label': 'Netral',
          'decision_margin': 0.0,
          'valence': 0.0,
          'arousal': 0.0,
          'physio_used': false,
          'simulated': false,
          'quality_passed': false,
          'face_tracked_ratio': 0.42,
          'pulse_snr_db': -6.0,
        })));
    await tester.pump();
    expect(find.text('Data belum cukup, ulangi'), findsOneWidget);
    expect(find.text('Netral'), findsNothing); // tidak ada tebakan kategori
    expect(find.textContaining('42%'), findsOneWidget);
    final p = posisiNormal(tester, find.text('Ulangi pemeriksaan'));
    status.terima(gestur(1, 'pointer', p.dx, p.dy));
    status.terima(gestur(2, 'select', p.dx, p.dy));
    await tester.pump();
    expect(status.layar, Layar.ukur);
    expect(sumber.perintah(), ['start_session', 'show_result', 'start_session']);
    status.terima(gestur(3, 'back'));
    await tester.pump();
    expect(status.layar, Layar.beranda);
  });

  testWidgets('status mikrofon: mendengarkan lalu kembali siap', (tester) async {
    final (_, status) = await pasang(tester);
    expect(find.text('Mikrofon tidak merekam'), findsOneWidget);
    await tester.tap(find.text('Perintah suara'));
    await tester.pump();
    expect(status.mikrofon, StatusMikrofon.mendengarkan);
    expect(find.text('Mendengarkan'), findsOneWidget);
    status.terima(PesanMasuk(Topik.niatSuara, pesan({'intent': 'tidak_dikenal', 'score': 0, 'source': 'simulasi'})));
    await tester.pump();
    expect(find.text('Mikrofon tidak merekam'), findsOneWidget);
    await tester.tap(find.text('Perintah suara'));
    await tester.pump(StatusCermin.batasDengar + const Duration(seconds: 1));
    expect(status.mikrofon, StatusMikrofon.siap); // tanpa jawaban layanan suara: kembali siap
  });

  testWidgets('kartu cuaca tampil selama fase ukur', (tester) async {
    final (_, status) = await pasang(tester);
    status.terima(PesanMasuk(
        Topik.cuaca,
        pesan({
          'temperature_c': 29.0,
          'humidity_pct': 70,
          'weather_code': 1000,
          'condition': 'Cerah',
          'observed_at': 1,
          'source': 'tomorrow.io',
          'stale': true,
        })));
    status.mulaiSesi();
    await tester.pump();
    expect(find.text('Sedang mengukur'), findsOneWidget);
    expect(find.text('Cerah'), findsOneWidget);
    expect(find.text('data lama'), findsOneWidget);
  });

  testWidgets('standby: tangan pertama membangunkan dan mengirim wake, bukan memilih', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1280));
    final sumber = SumberUji();
    final status = StatusCermin(sumber)..mulaiDengar();
    await tester.pumpWidget(AplikasiCermin(status: status));
    expect(status.layar, Layar.standby);
    expect(find.textContaining('sentuh layar'), findsOneWidget);
    expect(find.text('Mulai pemeriksaan'), findsNothing);
    status.terima(gestur(0, 'select', 0.5, 0.5));
    await tester.pump();
    expect(status.layar, Layar.beranda);
    expect(sumber.perintah(), ['wake']);
  });

  testWidgets('kembali ke standby setelah diam 90 detik, tidak saat mengukur', (tester) async {
    var sekarang = DateTime(2026, 12, 13, 10);
    await tester.binding.setSurfaceSize(const Size(800, 1280));
    final status = StatusCermin(SumberUji(), jam: () => sekarang, layarAwal: Layar.beranda)..mulaiDengar();
    await tester.pumpWidget(AplikasiCermin(status: status));
    sekarang = sekarang.add(const Duration(seconds: 91));
    status.cekDiam();
    expect(status.layar, Layar.standby);
    status.bangun();
    status.mulaiSesi();
    sekarang = sekarang.add(const Duration(seconds: 200));
    status.cekDiam();
    expect(status.layar, Layar.ukur);
  });

  testWidgets('cuaca simulasi retained tidak menandai hasil model nyata sebagai simulasi', (tester) async {
    final (_, status) = await pasang(tester);
    status.terima(PesanMasuk(
        Topik.cuaca,
        pesan({
          'temperature_c': 30.0,
          'humidity_pct': 70,
          'weather_code': 1000,
          'condition': 'Cerah',
          'observed_at': 1,
          'source': 'simulasi',
          'stale': false,
        })));
    await tester.pump();
    expect(status.simulasi, isFalse);
    expect(find.text('Data simulasi'), findsNothing);
    expect(find.text('cuaca simulasi'), findsOneWidget);
    status.terima(const PesanMasuk(Topik.cuaca, ''));
    await tester.pump();
    expect(status.cuaca, isNull);
    expect(status.pesanDitolak, 0);
  });

  testWidgets('SAM lewat gestur lalu hasil, check-in dicatat valid', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1280));
    final sumber = SumberUji();
    final status = StatusCermin(sumber, layarAwal: Layar.beranda)..mulaiDengar();
    await tester.pumpWidget(AplikasiCermin(status: status));
    status.mulaiSesi();
    status.terima(PesanMasuk(
        Topik.hasil,
        pesan({
          'mood_id': 3,
          'mood_label': 'Rileks',
          'decision_margin': 0.6,
          'valence': 0.4,
          'arousal': -0.3,
          'heart_rate_bpm': 70.0,
          'physio_used': true,
          'simulated': false,
        })));
    await tester.pump();
    expect(status.layar, Layar.sam);
    expect(find.text('Valence'), findsOneWidget);
    var p = posisiNormal(tester, find.text('7'));
    status.terima(gestur(1, 'pointer', p.dx, p.dy));
    status.terima(gestur(2, 'select', p.dx, p.dy));
    await tester.pump();
    expect(find.text('Arousal'), findsOneWidget);
    p = posisiNormal(tester, find.text('3'));
    status.terima(gestur(3, 'select', p.dx, p.dy));
    await tester.pump();
    expect(status.layar, Layar.hasil);
    expect(find.text('Model nyata'), findsOneWidget);
    expect(find.text('valence 7, arousal 3'), findsOneWidget);
    expect(find.text('tinggi'), findsOneWidget); // keyakinan mood dari decision_margin 0,6
    expect(status.riwayat.catatan.single.valid, isTrue);
    status.kembali();
    status.buka(Layar.tren);
    await tester.pump();
    expect(find.text('Check-in valid 1 dari minimal 15'), findsOneWidget);
    status.kembali();
    status.buka(Layar.pengaturan);
    await tester.pump();
    expect(find.text('30 hari, minimal 15 check-in valid'), findsOneWidget);
    expect(find.text('lima kali, hari ke-1, 8, 15, 22, 30'), findsOneWidget);
  });

  testWidgets('progress fase ukur 120 detik', (tester) async {
    var sekarang = DateTime(2026, 12, 13, 10);
    await tester.binding.setSurfaceSize(const Size(800, 1280));
    final status = StatusCermin(SumberUji(), jam: () => sekarang, layarAwal: Layar.beranda)..mulaiDengar();
    await tester.pumpWidget(AplikasiCermin(status: status));
    status.mulaiSesi();
    sekarang = sekarang.add(const Duration(seconds: 60));
    await tester.pump(const Duration(seconds: 1));
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(0.5, 0.01));
    expect(find.text('60'), findsOneWidget);
  });
}
