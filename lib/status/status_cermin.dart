// Keadaan tampilan cermin: layar aktif, hasil terakhir, kualitas sinyal, kursor gestur,
// rating SAM, riwayat check-in, dan lencana sumber. Semua pesan masuk lewat terima();
// semua pesan keluar lewat sumber.

import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../data/riwayat.dart';
import '../data/sumber.dart';
import '../kontrak/kontrak.dart';

/// Alur: standby -> beranda -> ukur (120 s) -> sam (bila data cukup) -> hasil.
/// Tren dan pengaturan dibuka dari beranda; napas dari beranda atau hasil.
enum Layar { standby, beranda, ukur, sam, hasil, tren, pengaturan, napas }

/// kurang = wajah tidak terdeteksi; lemah = wajah ada tetapi SNR pulsa di bawah ambang;
/// menunggu = belum ada pesan, atau wajah ada tetapi SNR belum terhitung (10 detik pertama).
enum StatusSinyal { menunggu, baik, kurang, lemah, terputus }

/// Status mikrofon yang ditampilkan: siap (tidak merekam) atau mendengarkan satu perintah.
/// Audio tidak pernah sampai ke UI; status ini hanya mengikuti permintaan dan niat suara.
enum StatusMikrofon { siap, mendengarkan }

/// Asal hasil yang ditampilkan sebagai lencana di kartu hasil.
enum SumberHasil { modelNyata, dataBelumCukup, simulasi }

class StatusCermin extends ChangeNotifier {
  StatusCermin(
    this.sumber, {
    DateTime Function()? jam,
    Riwayat? riwayat,
    this.tanyaSam = true,
    Layar layarAwal = Layar.standby,
  })  : _jam = jam ?? DateTime.now,
        riwayat = riwayat ?? Riwayat(),
        layar = layarAwal {
    _interaksiTerakhir = _jam();
  }

  /// Aturan 4.4 kontrak: tanpa signal/quality lebih dari 5 detik, sesi dianggap terputus.
  static const batasSinyal = Duration(seconds: 5);

  /// Tanpa interaksi selama ini, layar selain ukur dan SAM kembali ke standby.
  static const batasDiam = Duration(seconds: 90);

  final SumberPesan sumber;
  final DateTime Function() _jam;
  final Riwayat riwayat;

  /// Minta rating SAM setelah hasil yang lolos gerbang mutu (check-in data primer).
  bool tanyaSam;
  StreamSubscription<PesanMasuk>? _langganan;

  Layar layar;
  late DateTime _interaksiTerakhir;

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

  /// Rating SAM sesi berjalan (1..9). Valence ditanya dulu, lalu arousal.
  int? samValence;
  int? samArousal;
  CatatanCheckin? _catatanBerjalan;

  /// Lama tunggu niat suara: listen_s bawaan 4 s ditambah jeda jaringan.
  static const batasDengar = Duration(seconds: 7);

  /// Target yang bisa dipilih gestur: kunci -> aksi. Diisi oleh widget TargetGestur.
  final Map<Object, VoidCallback> target = {};
  Object? Function(Offset posisi)? cariTarget;

  String? _sesiGestur;
  int _seqTerakhir = -1;

  /// Lencana global hanya untuk sumber simulasi di dalam aplikasi atau hasil yang sedang
  /// tampil bertanda simulated. Cuaca dan suara simulasi ditandai di kartunya sendiri:
  /// dulu satu pesan cuaca simulasi yang di-retain broker membuat seluruh layar bertanda
  /// simulasi selamanya, walau hasil inferensi berasal dari model nyata (log Jetson 7 Des).
  bool get simulasi => sumber.simulasi || (hasil?.simulated ?? false);

  SumberHasil? get sumberHasil {
    final h = hasil;
    if (h == null) return null;
    if (h.simulated) return SumberHasil.simulasi;
    return h.dataCukup ? SumberHasil.modelNyata : SumberHasil.dataBelumCukup;
  }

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
    if (s.layak) return StatusSinyal.baik;
    if (!s.wajah) return StatusSinyal.kurang;
    // Jetson 13 Des: label "Wajah kurang terlihat" muncul saat wajah terdeteksi tetapi SNR
    // belum ada, sehingga pengguna mengira layar macet (ledger jetson2 butir 10).
    if (s.snrDb == null) return StatusSinyal.menunggu;
    return StatusSinyal.lemah;
  }

  void _interaksi() => _interaksiTerakhir = _jam();

  /// Dipanggil detak satu detik UI: kembali ke standby setelah diam terlalu lama.
  void cekDiam() {
    if (layar == Layar.standby || layar == Layar.ukur || layar == Layar.sam) return;
    if (_jam().difference(_interaksiTerakhir) >= batasDiam) {
      layar = Layar.standby;
      kursor = null;
      notifyListeners();
    }
  }

  /// Standby ke beranda; layanan suara menyapa lewat perintah wake.
  void bangun() {
    _interaksi();
    if (layar != Layar.standby) return;
    layar = Layar.beranda;
    _perintah('wake');
    notifyListeners();
  }

  void terima(PesanMasuk m) {
    try {
      switch (m.topik) {
        case Topik.hasil:
          final h = HasilInferensi.dariJson(m.payload);
          hasil = h;
          if (layar == Layar.ukur) {
            _catatanBerjalan = CatatanCheckin(
              waktu: _jam(),
              dataCukup: h.dataCukup,
              simulasi: h.simulated,
              moodLabel: h.dataCukup ? h.moodLabel : null,
              moodId: h.dataCukup ? h.moodId : null,
              stressLabel: h.dataCukup ? h.stressLabel : null,
            );
            samValence = null;
            samArousal = null;
            _interaksi();
            if (tanyaSam && h.dataCukup) {
              layar = Layar.sam;
            } else {
              _simpanCatatan();
              layar = Layar.hasil;
            }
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
          _selesaiDengar();
          _niat(s.niat);
        case Topik.cuaca:
          // Payload kosong = pesan retained dihapus layanan cuaca (mode mati atau mulai ulang).
          cuaca = m.payload.isEmpty ? null : Cuaca.dariJson(m.payload);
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
    if (g.jenis != JenisGestur.handLost) _interaksi();
    if (layar == Layar.standby && g.jenis != JenisGestur.handLost) {
      // Tangan pertama di depan cermin hanya membangunkan, tidak memilih tombol.
      bangun();
      if (g.jenis == JenisGestur.pointer) kursor = Offset(g.x!, g.y!);
      return;
    }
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
    _interaksi();
    if (layar == Layar.standby) bangun();
    switch (n) {
      case NiatSuara.mulaiSesi:
        mulaiSesi();
      case NiatSuara.lihatHasil:
        if (hasil != null && layar != Layar.sam) layar = Layar.hasil;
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
    _interaksi();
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

  /// Rating SAM 1..9 untuk dimensi yang sedang ditanya. Setelah arousal, hasil tampil.
  void pilihSam(int nilai) {
    if (layar != Layar.sam || nilai < 1 || nilai > 9) return;
    _interaksi();
    if (samValence == null) {
      samValence = nilai;
    } else {
      samArousal = nilai;
      _catatanBerjalan
        ?..samValence = samValence
        ..samArousal = samArousal;
      _simpanCatatan();
      layar = Layar.hasil;
    }
    notifyListeners();
  }

  /// Lewati SAM: hasil tetap tampil, check-in dicatat tidak valid.
  void lewatiSam() {
    if (layar != Layar.sam) return;
    _interaksi();
    _simpanCatatan();
    layar = Layar.hasil;
    notifyListeners();
  }

  void _simpanCatatan() {
    final c = _catatanBerjalan;
    if (c == null) return;
    riwayat.tambah(c);
    _catatanBerjalan = null;
  }

  void buka(Layar tujuan) {
    _interaksi();
    if (layar == Layar.ukur || layar == Layar.sam) return;
    layar = tujuan;
    notifyListeners();
  }

  void bukaNapas() {
    _interaksi();
    if (layar == Layar.ukur || layar == Layar.sam) return;
    layar = Layar.napas;
    _perintah('show_intervention', {'type': 'breathing'});
    notifyListeners();
  }

  void kembali() {
    _interaksi();
    if (layar == Layar.beranda || layar == Layar.standby) return;
    if (layar == Layar.ukur) _perintah('end_session');
    if (layar == Layar.sam) {
      lewatiSam();
      return;
    }
    layar = Layar.beranda;
    notifyListeners();
  }

  void dengar() {
    _interaksi();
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
