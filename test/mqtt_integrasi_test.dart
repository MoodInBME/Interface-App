// Uji integrasi dengan broker dan layanan Software-Architecture yang sedang berjalan.
// Dilewati kecuali MOODIN_UJI_BROKER diisi host:port, misalnya:
//   $env:MOODIN_UJI_BROKER = "localhost:18830"; flutter test test/mqtt_integrasi_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodin_cermin/data/sumber_mqtt.dart';
import 'package:moodin_cermin/kontrak/kontrak.dart';
import 'package:moodin_cermin/status/status_cermin.dart';

void main() {
  final broker = Platform.environment['MOODIN_UJI_BROKER'];

  test('menerima gestur, cuaca retained, dan niat suara dari layanan simulasi', () async {
    final i = broker!.lastIndexOf(':');
    final sumber = SumberMqtt(host: broker.substring(0, i), port: int.parse(broker.substring(i + 1)));
    final status = StatusCermin(sumber)..mulaiDengar();
    final topik = <String, int>{};
    final sub = sumber.pesan.listen((m) => topik[m.topik] = (topik[m.topik] ?? 0) + 1);
    await sumber.mulai();
    status.dengar();
    status.mulaiSesi(); // layanan gestur harus diam selama fase ukur
    await Future<void>.delayed(const Duration(seconds: 2));
    final gesturSaatUkur = topik[Topik.gestur] ?? 0;
    await Future<void>.delayed(const Duration(seconds: 2));
    final gesturSesudahDua = topik[Topik.gestur] ?? 0;
    status.kembali(); // end_session: gestur menyala lagi
    await Future<void>.delayed(const Duration(seconds: 7));
    await sub.cancel();
    await sumber.tutup();

    // ignore: avoid_print
    print('pesan per topik: $topik, ditolak: ${status.pesanDitolak}');
    expect(status.pesanDitolak, 0);
    expect(status.cuaca, isNotNull);
    expect(status.cuaca!.simulasi, isTrue);
    expect(topik[Topik.niatSuara], greaterThanOrEqualTo(1));
    // Pesan yang masih dalam perjalanan saat perintah dikirim boleh tiba, sesudahnya harus diam.
    expect(gesturSesudahDua - gesturSaatUkur, 0);
    expect(topik[Topik.gestur]! - gesturSesudahDua, greaterThan(30));
  }, skip: broker == null ? 'MOODIN_UJI_BROKER tidak diisi' : false, timeout: const Timeout(Duration(seconds: 40)));
}
