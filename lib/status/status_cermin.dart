// Keadaan tampilan cermin: layar aktif, hasil terakhir, kualitas sinyal, kursor gestur,
// dan lencana simulasi. Semua pesan masuk lewat terima(); semua pesan keluar lewat sumber.

import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../data/sumber.dart';
import '../kontrak/kontrak.dart';

enum Layar { beranda, ukur, hasil, napas }

enum StatusSinyal { menunggu, baik, kurang, terputus }

/// Status mikrofon yang ditampilkan: siap (tidak merekam) atau mendengarkan satu perintah.
/// Audio tidak pernah sampai ke UI; status ini hanya mengikuti permintaan dan niat suara.
enum StatusMikrofon { siap, mendengarkan }

class StatusCermin extends ChangeNotifier {
  StatusCermin(this.sumber, {DateTime Function()? jam}) : _jam = jam ?? DateTime.now;

  /// Aturan 4.4 kontrak: tanpa signal/quality lebih dari 5 detik, sesi dianggap terputus.
  static const batasSinyal = Duration(seconds: 5);

  final SumberPesan sumber;
  final DateTime Function() _jam;
  StreamSubscription<PesanMasuk>? _langganan;

  Layar layar = Layar.beranda;

  /// Waktu fase ukur dimulai, untuk hitung mundur di layar ukur.
  DateTime? mulaiUkurPada;
  HasilInferensi? hasil;
  KualitasSinyal? sinyal;
  DateTime? _sinyalTerakhir;
  Cuaca? cuaca;
  bool sorotCuaca = false;
  bool brokerTersambung = false;
  Offset? kursor;
  int pesanDitolak = 0;
  String? galatTerakhir;
  StatusMikrofon mikrofon = StatusMikrofon.siap;
  Timer? _batasDengar;

  /// Lama tunggu niat suara: listen_s bawaan 4 s ditambah jeda jaringan.
  static const batasDengar = Duration(seconds: 7);

  /// Target yang bisa dipilih gestur: kunci -> aksi. Diisi oleh widget TargetGestur.
  final Map<Object, VoidCallback> target = {};
  Object? Function(Offset posisi)? cariTarget;

  String? _sesiGestur;
  int _seqTerakhir = -1;
  bool _simulasiDariPesan = false;

  bool get simulasi => sumber.simulasi || _simulasiDariPesan;

  void mulaiDengar() {
    _langganan = sumber.pesan.listen(terima);
    sumber.tersambung.listen((v) {
      brokerTersambung = v;
      notifyListeners();
    });
  }

  DateTime sekarang() => _jam();

  StatusSinyal get statusSinyal {
    final s = sinyal;
    final t = _sinyalTerakhir;
    if (s == null || t == null) return StatusSinyal.menunggu;
    if (_jam().difference(t) > batasSinyal) return StatusSinyal.terputus;
    return s.layak ? StatusSinyal.baik : StatusSinyal.kurang;
  }

  void terima(PesanMasuk m) {
    try {
      switch (m.topik) {
        case Topik.hasil:
          final h = HasilInferensi.dariJson(m.payload);
          hasil = h;
          _simulasiDariPesan |= h.simulated;
          if (layar == Layar.ukur) {
            layar = Layar.hasil;
            // Memberi tahu layanan gestur bahwa fase ukur selesai.
            _perintah('show_result', {'screen': 'result'});
          }
        case Topik.kualitasSinyal:
          sinyal = KualitasSinyal.dariJson(m.payload);
          _sinyalTerakhir = _jam();
        case Topik.gestur:
          _gestur(PeristiwaGestur.dariJson(m.payload));
        case Topik.niatSuara:
          final s = PeristiwaSuara.dariJson(m.payload);
          _simulasiDariPesan |= s.simulasi;
          _selesaiDengar();
          _niat(s.niat);
        case Topik.cuaca:
          final c = Cuaca.dariJson(m.payload);
          cuaca = c;
          _simulasiDariPesan |= c.simulasi;
        default:
          return;
      }
    } on PesanTidakSah catch (e) {
      pesanDitolak++;
      galatTerakhir = '${m.topik}: ${e.alasan}';
    }
    notifyListeners();
  }

  void _gestur(PeristiwaGestur g) {
    // QoS 1 boleh terkirim ulang; seq yang tidak naik dibuang (kontrak 3.5).
    if (g.sessionId != _sesiGestur) {
      _sesiGestur = g.sessionId;
      _seqTerakhir = -1;
    }
    if (g.seq <= _seqTerakhir) return;
    _seqTerakhir = g.seq;
    switch (g.jenis) {
      case JenisGestur.pointer:
        kursor = Offset(g.x!, g.y!);
      case JenisGestur.select:
        kursor = Offset(g.x!, g.y!);
        final kunci = cariTarget?.call(kursor!);
        target[kunci]?.call();
      case JenisGestur.back:
        kembali();
      case JenisGestur.handLost:
        kursor = null;
    }
  }

  void _niat(NiatSuara n) {
    switch (n) {
      case NiatSuara.mulaiSesi:
        mulaiSesi();
      case NiatSuara.lihatHasil:
        if (hasil != null) layar = Layar.hasil;
      case NiatSuara.kembali:
        kembali();
      case NiatSuara.cuaca:
        layar = Layar.beranda;
        sorotCuaca = true;
      case NiatSuara.latihanNapas:
        bukaNapas();
      case NiatSuara.tidakDikenal:
        break;
    }
  }

  void _perintah(String perintah, [Map<String, Object?> params = const {}]) {
    sumber.kirim(Topik.perintahUi, perintahUi(sumber.sessionId, perintah, params));
  }

  void mulaiSesi() {
    if (layar == Layar.ukur) return;
    hasil = null;
    sinyal = null;
    sorotCuaca = false;
    _sinyalTerakhir = null;
    layar = Layar.ukur;
    mulaiUkurPada = _jam();
    kursor = null;
    _perintah('start_session');
    notifyListeners();
  }

  void bukaNapas() {
    layar = Layar.napas;
    _perintah('show_intervention', {'type': 'breathing'});
    notifyListeners();
  }

  void kembali() {
    if (layar == Layar.beranda) return;
    if (layar == Layar.ukur) _perintah('end_session');
    layar = Layar.beranda;
    notifyListeners();
  }

  void dengar() {
    if (mikrofon == StatusMikrofon.mendengarkan) return;
    sumber.kirim(Topik.permintaanSuara, permintaanDengar(sumber.sessionId));
    mikrofon = StatusMikrofon.mendengarkan;
    _batasDengar?.cancel();
    _batasDengar = Timer(batasDengar, () {
      _selesaiDengar();
      notifyListeners();
    });
    notifyListeners();
  }

  void _selesaiDengar() {
    _batasDengar?.cancel();
    _batasDengar = null;
    mikrofon = StatusMikrofon.siap;
  }

  @override
  void dispose() {
    _batasDengar?.cancel();
    _langganan?.cancel();
    super.dispose();
  }
}
