// Tampilan cermin MoodIn.
//
//   flutter run -d linux                                  broker localhost:1883
//   flutter run -d windows --dart-define=MOODIN_SIMULASI=true   tanpa broker (uji di PC)
//   flutter run -d linux --dart-define=MOODIN_BROKER=192.168.1.10:1883
//   flutter run -d linux --dart-define=MOODIN_RIWAYAT=/home/nvidia/moodin_data/riwayat.json

import 'package:flutter/material.dart';

import 'data/riwayat.dart';
import 'data/sumber.dart';
import 'data/sumber_mqtt.dart';
import 'status/status_cermin.dart';
import 'ui/cermin.dart';

const _simulasi = bool.fromEnvironment('MOODIN_SIMULASI');
const _broker = String.fromEnvironment('MOODIN_BROKER', defaultValue: 'localhost:1883');

/// Berkas JSON riwayat check-in (angka agregat, tanpa citra). Kosong = hanya di memori.
const _berkasRiwayat = String.fromEnvironment('MOODIN_RIWAYAT');

SumberPesan buatSumber() {
  if (_simulasi) return SumberSimulasi();
  final i = _broker.lastIndexOf(':');
  final port = i > 0 ? int.tryParse(_broker.substring(i + 1)) : null;
  if (port == null) {
    throw ArgumentError('MOODIN_BROKER $_broker tidak sah. Tulis host:port, mis. localhost:1883.');
  }
  return SumberMqtt(host: _broker.substring(0, i), port: port);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sumber = buatSumber();
  final riwayat = Riwayat(berkas: _berkasRiwayat.isEmpty ? null : _berkasRiwayat)..muat();
  final status = StatusCermin(sumber, riwayat: riwayat)..mulaiDengar();
  runApp(AplikasiCermin(status: status));
  try {
    await sumber.mulai();
  } on StateError catch (e) {
    // Lencana "Broker terputus" tetap tampil; pesan rinci untuk yang menjalankan dari terminal.
    debugPrint(e.message);
  }
}
