// Tangkapan layar mode simulasi 1080 x 1920 untuk ditinjau terhadap Spesifikasi UI v1.
// Dilewati kecuali MOODIN_TANGKAPAN berisi folder keluaran di luar repo, misalnya:
//   $env:MOODIN_TANGKAPAN = "C:\Users\Jeremia\MoodIn\_TA_Repo_Tools\desain_ui\tangkapan"
//   flutter test test/tangkapan_test.dart
//
// Uji widget memakai huruf Ahem (kotak). Untuk tangkapan, huruf sistem yang setara metrik
// dengan Arimo dimuat dengan nama keluarga Arimo, dan ikon Material dari SDK Flutter.

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodin_cermin/data/sumber.dart';
import 'package:moodin_cermin/kontrak/kontrak.dart';
import 'package:moodin_cermin/status/status_cermin.dart';
import 'package:moodin_cermin/ui/cermin.dart';

class _SumberDiam implements SumberPesan {
  _SumberDiam({this.simulasi = true});
  @override
  Stream<PesanMasuk> get pesan => const Stream.empty();
  // Sumber bukan simulasi dianggap tersambung ke broker agar pita atas tidak menulis terputus.
  @override
  Stream<bool> get tersambung => simulasi ? const Stream.empty() : Stream.value(true);
  @override
  final bool simulasi;
  @override
  String get sessionId => 'tangkapan';
  @override
  Future<void> mulai() async {}
  @override
  void kirim(String topik, String payload) {}
  @override
  Future<void> tutup() async {}
}

String _pesan(Map<String, Object?> isi, {String versi = '2.1.0'}) =>
    jsonEncode({'schema_version': versi, 'session_id': 'sim', 'ts': 1, ...isi});

Future<void> _muatHuruf(String keluarga, List<String> berkas) async {
  final loader = FontLoader(keluarga);
  var ada = false;
  for (final b in berkas) {
    final f = File(b);
    if (f.existsSync()) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      ada = true;
    }
  }
  if (ada) await loader.load();
}

void main() {
  final folder = Platform.environment['MOODIN_TANGKAPAN'];

  testWidgets('tangkapan layar standby, beranda, ukur, SAM, hasil, tren, pengaturan, napas', (tester) async {
    final win = Platform.environment['WINDIR'] ?? r'C:\Windows';
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '';
    await tester.runAsync(() async {
      await _muatHuruf('Arimo', [
        '$win\\Fonts\\arial.ttf',
        '$win\\Fonts\\arialbd.ttf',
        '/usr/share/fonts/truetype/croscore/Arimo-Regular.ttf',
        '/usr/share/fonts/truetype/croscore/Arimo-Bold.ttf',
      ]);
      await _muatHuruf('MaterialIcons', ['$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
    });
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final status = StatusCermin(_SumberDiam(), jam: () => DateTime(2026, 12, 1, 9, 30, 20))..mulaiDengar();
    final batas = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: batas, child: AplikasiCermin(status: status)));
    final keluar = Directory(folder!)..createSync(recursive: true);

    Future<void> simpan(String nama) async {
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() async {
        final rb = batas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await rb.toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${keluar.path}${Platform.pathSeparator}$nama.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    status.terima(PesanMasuk(
        Topik.cuaca,
        _pesan({
          'temperature_c': 30.5,
          'humidity_pct': 71,
          'weather_code': 1101,
          'condition': 'Berawan sebagian',
          'observed_at': 1,
          'source': 'simulasi',
          'stale': false,
        })));
    await simpan('00_standby');
    status.bangun();
    await simpan('01_beranda');

    status.mulaiSesi();
    status.terima(PesanMasuk(Topik.kualitasSinyal, _pesan({'face_detected': true, 'snr_db': 5.2})));
    await simpan('02_ukur');

    status.terima(PesanMasuk(
        Topik.hasil,
        _pesan({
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
        }, versi: '2.2.0')));
    await simpan('03a_sam_valence');
    status.pilihSam(7);
    await simpan('03b_sam_arousal');
    status.pilihSam(3);
    status.terima(PesanMasuk(
        Topik.gestur, _pesan({'seq': 1, 'gesture': 'pointer', 'x': 0.5, 'y': 0.78, 'score': 0.9})));
    await simpan('03_hasil');

    status.bukaNapas();
    await tester.pump(const Duration(seconds: 3));
    await simpan('04_napas');
    status.buka(Layar.tren);
    await simpan('09_tren_30_hari');
    status.buka(Layar.pengaturan);
    await simpan('10_pengaturan');

    // Varian: hasil dari kontrak 2.1.0 tanpa field stres, dan layar ukur dengan sinyal buruk.
    status.kembali();
    status.mulaiSesi();
    status.terima(PesanMasuk(Topik.kualitasSinyal, _pesan({'face_detected': false, 'snr_db': 0.0})));
    await simpan('05_ukur_sinyal_buruk');
    status.terima(PesanMasuk(
        Topik.hasil,
        _pesan({
          'mood_id': 1,
          'mood_label': 'Cemas',
          'decision_margin': 0.4,
          'valence': -0.4,
          'arousal': 0.5,
          'heart_rate_bpm': 88.0,
          'hrv_ms': null,
          'physio_used': true,
          'simulated': true,
        })));
    status.lewatiSam();
    await simpan('06_hasil_tanpa_stres');

    // Sesi 16: gerbang mutu gagal (usulan 2.2.0) dan hasil model nyata, dari sumber bukan
    // simulasi agar pita atas tidak memuat lencana simulasi dari pesan sebelumnya.
    final nyata = StatusCermin(_SumberDiam(simulasi: false), jam: () => DateTime(2026, 12, 1, 9, 30, 20))
      ..mulaiDengar();
    await tester.pumpWidget(RepaintBoundary(key: batas, child: AplikasiCermin(status: nyata)));
    nyata.mulaiSesi();
    nyata.terima(PesanMasuk(
        Topik.hasil,
        _pesan({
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
        }, versi: '2.2.0')));
    await simpan('07_hasil_data_belum_cukup');
    nyata.mulaiSesi();
    nyata.terima(PesanMasuk(
        Topik.hasil,
        _pesan({
          'mood_id': 0,
          'mood_label': 'Ceria',
          'decision_margin': 0.7,
          'valence': 0.5,
          'arousal': 0.4,
          'heart_rate_bpm': 81.0,
          'physio_used': true,
          'simulated': false,
          'quality_passed': true,
          'face_tracked_ratio': 0.97,
          'pulse_snr_db': 4.2,
        }, versi: '2.2.0')));
    nyata.pilihSam(6);
    nyata.pilihSam(4);
    await simpan('08_hasil_model_nyata');
    expect(keluar.listSync().whereType<File>().where((f) => f.path.endsWith('.png')).length, greaterThanOrEqualTo(12));
  }, skip: folder == null);
}
