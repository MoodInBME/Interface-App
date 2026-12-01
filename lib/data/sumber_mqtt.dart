// Sumber pesan dari broker MQTT lokal (ADR-10: port 1883, tanpa TLS).
//
// Kredensial broker dibaca dari variabel lingkungan MOODIN_MQTT_USER dan MOODIN_MQTT_PASS
// saat aplikasi berjalan, tidak pernah ditulis di kode atau berkas konfigurasi.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../kontrak/kontrak.dart';
import 'sumber.dart';

class SumberMqtt implements SumberPesan {
  SumberMqtt({required this.host, this.port = 1883})
      : sessionId = 'ui_${DateTime.now().toUtc().millisecondsSinceEpoch}_'
            '${Random().nextInt(0xffff).toRadixString(16).padLeft(4, '0')}';

  final String host;
  final int port;
  @override
  final String sessionId;

  late final MqttServerClient _klien;
  final _pesan = StreamController<PesanMasuk>.broadcast();
  final _status = StreamController<bool>.broadcast();
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _langganan;

  @override
  bool get simulasi => false;

  @override
  Stream<PesanMasuk> get pesan => _pesan.stream;

  @override
  Stream<bool> get tersambung => _status.stream;

  @override
  Future<void> mulai() async {
    _klien = MqttServerClient.withPort(host, 'moodin-ui-cermin-$pid', port)
      ..keepAlivePeriod = 30
      ..autoReconnect = true
      ..logging(on: false)
      ..onConnected = (() => _status.add(true))
      ..onDisconnected = (() => _status.add(false))
      ..onAutoReconnected = _langgan;
    _klien.connectionMessage =
        MqttConnectMessage().withClientIdentifier('moodin-ui-cermin-$pid').startClean();
    final env = Platform.environment;
    try {
      await _klien.connect(env['MOODIN_MQTT_USER'], env['MOODIN_MQTT_PASS']);
    } on Exception catch (e) {
      _status.add(false);
      throw StateError('Broker MQTT $host:$port tidak bisa dihubungi ($e). '
          'Jalankan mosquitto atau buka aplikasi dengan --dart-define=MOODIN_SIMULASI=true.');
    }
    _langgan();
    _langganan = _klien.updates?.listen((daftar) {
      for (final m in daftar) {
        final p = m.payload;
        if (p is MqttPublishMessage) {
          _pesan.add(PesanMasuk(m.topic, utf8.decode(p.payload.message, allowMalformed: true)));
        }
      }
    });
  }

  void _langgan() {
    for (final t in Topik.dilanggan) {
      _klien.subscribe(t, MqttQos.atLeastOnce);
    }
  }

  @override
  void kirim(String topik, String payload) {
    if (_klien.connectionStatus?.state != MqttConnectionState.connected) return;
    final b = MqttClientPayloadBuilder()..addUTF8String(payload);
    _klien.publishMessage(topik, MqttQos.atLeastOnce, b.payload!);
  }

  @override
  Future<void> tutup() async {
    await _langganan?.cancel();
    _klien.disconnect();
    await _pesan.close();
    await _status.close();
  }
}
