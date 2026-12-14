// Layar cermin: standby, beranda, ukur, SAM, hasil, tren 30 hari, pengaturan, dan napas,
// ditambah lencana status dan kursor gestur.
// Tata letak mengikuti Spesifikasi UI MoodIn v1 bagian 5 pada kanvas 1080 x 1920 yang
// diskalakan ke layar. Tidak ada layar foto, pendaftaran wajah, atau pratinjau kamera
// (ISU-055, ADR-14): pengguna sudah melihat pantulannya sendiri di cermin.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/riwayat.dart';
import '../kontrak/kontrak.dart';
import '../status/status_cermin.dart';
import 'tema.dart';

/// Lama fase ukur yang ditampilkan sebagai hitung mundur dan progress. Mengikuti fase_ukur
/// di config Software-Architecture (120 s, window HRV keputusan bimbingan 8 Des); belum
/// dikirim lewat kontrak, jadi diset saat build.
const durasiUkurS = int.fromEnvironment('MOODIN_DURASI_UKUR_S', defaultValue: AturanCheckin.faseUkurS);

const kunciKanvas = ValueKey('kanvas_cermin');

const _namaBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

class AplikasiCermin extends StatelessWidget {
  const AplikasiCermin({super.key, required this.status});
  final StatusCermin status;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MoodIn',
      debugShowCheckedModeBanner: false,
      theme: temaCermin(),
      home: LayarCermin(status: status),
    );
  }
}

class LayarCermin extends StatefulWidget {
  const LayarCermin({super.key, required this.status});
  final StatusCermin status;

  @override
  State<LayarCermin> createState() => _LayarCerminState();
}

class _LayarCerminState extends State<LayarCermin> {
  final _akar = GlobalKey();
  final Map<String, GlobalKey> _kunci = {};
  late final Timer _detakDiam;

  StatusCermin get s => widget.status;

  @override
  void initState() {
    super.initState();
    s.cariTarget = _cariTarget;
    _detakDiam = Timer.periodic(const Duration(seconds: 1), (_) => s.cekDiam());
  }

  @override
  void dispose() {
    _detakDiam.cancel();
    super.dispose();
  }

  /// Posisi kursor [0, 1] pada kanvas ke tombol di bawahnya, lewat kotak render tiap tombol.
  Object? _cariTarget(Offset posisi) {
    final akar = _akar.currentContext?.findRenderObject() as RenderBox?;
    if (akar == null) return null;
    final titik = akar.localToGlobal(
      Offset(posisi.dx * akar.size.width, posisi.dy * akar.size.height),
    );
    for (final e in _kunci.entries) {
      final kotak = e.value.currentContext?.findRenderObject() as RenderBox?;
      if (kotak == null || !kotak.attached) continue;
      final kiriAtas = kotak.localToGlobal(Offset.zero);
      final kananBawah = kotak.localToGlobal(kotak.size.bottomRight(Offset.zero));
      if (Rect.fromPoints(kiriAtas, kananBawah).contains(titik)) return e.key;
    }
    return null;
  }

  Widget _tombol(String id, String label, VoidCallback aksi,
      {bool utama = false, IconData? ikon, double lebar = 720}) {
    final kunci = _kunci.putIfAbsent(id, GlobalKey.new);
    s.target[id] = aksi;
    final isi = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ikon != null) ...[Icon(ikon, size: SkalaHuruf.isi * 1.2), const SizedBox(width: Jarak.s)],
        // Label panjang diperkecil, bukan dipotong, bila tidak muat di lebar tombol.
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label))),
      ],
    );
    final bentuk = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radius.kartu));
    const pad = EdgeInsets.symmetric(horizontal: Jarak.xl, vertical: Jarak.m);
    // Tinggi minimal 96 px agar target sentuh dan kursor gestur cukup besar (tema.dart).
    const ukuranMin = Size(targetMinimal * 2, targetMinimal);
    final gaya = Theme.of(context).textTheme.labelLarge;
    return Padding(
      key: kunci,
      padding: const EdgeInsets.symmetric(vertical: Jarak.xs),
      child: SizedBox(
        width: lebar,
        child: utama
            ? FilledButton(
                onPressed: aksi,
                style: FilledButton.styleFrom(
                  padding: pad,
                  minimumSize: ukuranMin,
                  shape: bentuk,
                  textStyle: gaya,
                  backgroundColor: Warna.pengukuran,
                  foregroundColor: Warna.teks,
                ),
                child: isi,
              )
            : OutlinedButton(
                onPressed: aksi,
                style: OutlinedButton.styleFrom(
                  padding: pad,
                  minimumSize: ukuranMin,
                  shape: bentuk,
                  textStyle: gaya,
                  foregroundColor: Warna.teks,
                  side: const BorderSide(color: Warna.garis, width: 2),
                ),
                child: isi,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        s.target.clear();
        final isi = switch (s.layar) {
          Layar.standby => _standby(context),
          Layar.beranda => _beranda(context),
          Layar.ukur => _ukur(context),
          Layar.sam => _sam(context),
          Layar.hasil => _hasil(context),
          Layar.tren => _tren(context),
          Layar.pengaturan => _pengaturan(context),
          Layar.napas => _napas(context),
        };
        return Scaffold(
          body: Center(
            child: FittedBox(
              child: SizedBox(
                key: kunciKanvas,
                width: Kanvas.lebar,
                height: Kanvas.tinggi,
                child: Stack(
                  key: _akar,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(Kanvas.tepiAman),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: Kanvas.tinggiPitaAtas, child: _pitaAtas()),
                          Expanded(child: isi),
                        ],
                      ),
                    ),
                    if (s.kursor != null)
                      Positioned(
                        left: s.kursor!.dx * Kanvas.lebar - _Kursor.diameter / 2,
                        top: s.kursor!.dy * Kanvas.tinggi - _Kursor.diameter / 2,
                        child: const IgnorePointer(child: _Kursor()),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pitaAtas() {
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Jarak.s,
      runSpacing: Jarak.xs,
      children: [
        if (s.simulasi) const _LencanaSimulasi(),
        if (!s.simulasi && !s.brokerTersambung) const _Lencana('Broker terputus', Warna.terputus),
      ],
    );
  }

  // Di layar ukur lencana sinyal hanya tampil besar di tengah, tidak diulang di pita atas.
  Widget _lencanaSinyal({bool besar = false}) {
    final (teks, warna) = switch (s.statusSinyal) {
      StatusSinyal.menunggu => ('Menunggu sinyal', Warna.terputus),
      StatusSinyal.baik => ('Sinyal baik', Warna.sinyalBaik),
      StatusSinyal.kurang => ('Sinyal buruk', Warna.sinyalBuruk),
      StatusSinyal.lemah => ('Sinyal lemah', Warna.sinyalBuruk),
      StatusSinyal.terputus => ('Sinyal terputus', Warna.terputus),
    };
    return _Lencana(teks, warna, besar: besar);
  }

  /// Standby: jam besar dan cuaca. Tangan di depan kamera, sentuhan, atau suara membangunkan.
  Widget _standby(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = s.cuaca;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: s.bangun,
      child: Column(
        children: [
          const SizedBox(height: Jarak.xxl * 3),
          _Jam(status: s),
          const SizedBox(height: Jarak.xxl),
          if (c != null) _KartuCuaca(cuaca: c, sorot: false),
          const Spacer(),
          Text('Angkat tangan atau sentuh layar untuk mulai.',
              style: t.bodyLarge!.copyWith(color: Warna.teksRedup), textAlign: TextAlign.center),
          const SizedBox(height: Jarak.xxl),
        ],
      ),
    );
  }

  Widget _beranda(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = s.cuaca;
    return Column(
      children: [
        // Jam besar ada di standby; beranda memberi ruang untuk lima tombol bertarget 96 px.
        const SizedBox(height: Jarak.xl),
        Text('Selamat datang', style: t.headlineMedium, textAlign: TextAlign.center),
        const Spacer(),
        _tombol('mulai', 'Mulai pemeriksaan', s.mulaiSesi, utama: true),
        _tombol('tren', 'Tren 30 hari', () => s.buka(Layar.tren)),
        _tombol('napas', 'Latihan napas', s.bukaNapas),
        _tombol('suara', 'Perintah suara', s.dengar, ikon: Icons.mic_none),
        _tombol('pengaturan', 'Pengaturan', () => s.buka(Layar.pengaturan)),
        _StatusMikrofon(status: s.mikrofon),
        const SizedBox(height: Jarak.s),
        Text('Tunjuk tombol, lalu cubit untuk memilih.', style: t.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.l),
        if (c != null) _KartuCuaca(cuaca: c, sorot: s.sorotCuaca),
      ],
    );
  }

  Widget _ukur(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pesan = switch (s.statusSinyal) {
      StatusSinyal.kurang => 'Wajah kurang terlihat. Hadap ke cermin.',
      StatusSinyal.terputus => 'Sinyal terhenti. Pastikan wajah terlihat kamera.',
      StatusSinyal.lemah => 'Sinyal denyut lemah. Tetap diam dan jangan bicara.',
      StatusSinyal.menunggu => 'Mengumpulkan sinyal. Tetap diam dan jangan bicara.',
      _ => 'Tetap diam dan jangan bicara.',
    };
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Sedang mengukur', style: t.headlineLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        _HitungMundur(status: s),
        const SizedBox(height: Jarak.l),
        _ProgressUkur(status: s),
        const SizedBox(height: Jarak.xl),
        Text(pesan, style: t.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        _lencanaSinyal(besar: true),
        const SizedBox(height: Jarak.xxl),
        _tombol('batal', 'Batal', s.kembali),
        // Cuaca tetap terlihat selama fase ukur; data basi ditandai, dan kegagalan layanan
        // cuaca tidak memengaruhi pengukuran karena prosesnya terpisah (ADR-17).
        if (s.cuaca != null) ...[
          const SizedBox(height: Jarak.xl),
          _KartuCuaca(cuaca: s.cuaca!, sorot: false),
        ],
      ],
    );
  }

  /// SAM lewat gestur atau sentuhan: valence lalu arousal, skala 1..9 (Bradley dan Lang).
  Widget _sam(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final valence = s.samValence == null;
    final (judul, kiri, kanan) = valence
        ? ('Valence', 'tidak menyenangkan', 'menyenangkan')
        : ('Arousal', 'tenang', 'bersemangat');
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Bagaimana perasaan Anda?', style: t.headlineLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.m),
        Text(judul, style: t.headlineMedium!.copyWith(color: Warna.akuisisi)),
        const SizedBox(height: Jarak.s),
        Text('1 = $kiri, 9 = $kanan', style: t.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Jarak.m,
          children: [
            for (var n = 1; n <= 9; n++)
              _tombol('sam_${valence ? 'v' : 'a'}_$n', '$n', () => s.pilihSam(n),
                  utama: n == 5, lebar: 280),
          ],
        ),
        const SizedBox(height: Jarak.xl),
        Text(valence ? 'Langkah 1 dari 2' : 'Langkah 2 dari 2', style: t.bodyMedium),
        const SizedBox(height: Jarak.l),
        _tombol('lewati_sam', 'Lewati', s.lewatiSam),
      ],
    );
  }

  Widget _hasil(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final h = s.hasil;
    if (h == null) {
      return Center(child: Text('Belum ada hasil.', style: t.bodyLarge, textAlign: TextAlign.center));
    }
    String angka(double? v, String satuan) =>
        h.physioUsed && v != null ? '${v.toStringAsFixed(0)} $satuan' : 'tidak tersedia';
    if (!h.dataCukup) {
      // Gerbang mutu gagal: tidak ada kategori atau angka yang ditampilkan sebagai hasil.
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _LencanaSumber(sumber: s.sumberHasil!),
          const SizedBox(height: Jarak.l),
          Text('Data belum cukup, ulangi', style: t.headlineLarge, textAlign: TextAlign.center),
          const SizedBox(height: Jarak.m),
          Text(
            _alasanGerbang(h),
            style: t.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Jarak.xxl),
          _tombol('ulangi', 'Ulangi pemeriksaan', s.mulaiSesi, utama: true),
          _tombol('kembali', 'Kembali', s.kembali),
        ],
      );
    }
    // Isi bisa digulir dan tombol tetap di bawah, agar baris SAM dan keyakinan tidak
    // mendorong tombol keluar layar.
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: Jarak.l),
                _LencanaSumber(sumber: s.sumberHasil!),
                const SizedBox(height: Jarak.m),
                _KartuHasil(hasil: h, samValence: s.samValence, samArousal: s.samArousal),
                const SizedBox(height: Jarak.xl),
                Row(
                  children: [
                    Expanded(child: _Angka(label: 'Detak jantung', nilai: angka(h.heartRateBpm, 'bpm'))),
                    const SizedBox(width: Jarak.m),
                    // hrv_ms di kontrak adalah RMSSD; nama fitur ditulis apa adanya.
                    Expanded(child: _Angka(label: 'RMSSD', nilai: angka(h.hrvMs, 'ms'))),
                  ],
                ),
                const SizedBox(height: Jarak.l),
                Text('Hasil ini bukan diagnosis medis.', style: t.bodyMedium, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
        const SizedBox(height: Jarak.m),
        _tombol('kembali', 'Kembali', s.kembali, utama: true),
        _tombol('napas_hasil', 'Latihan napas', s.bukaNapas),
      ],
    );
  }

  /// Tren 30 hari dari riwayat check-in di perangkat: satu titik per hari berwarna mood.
  Widget _tren(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final kini = s.sekarang();
    final catatan = s.riwayat.dalamHari(kini);
    final valid = s.riwayat.jumlahValid(kini);
    final perHari = <int, CatatanCheckin>{};
    final awal = DateTime(kini.year, kini.month, kini.day).subtract(const Duration(days: AturanCheckin.durasiHari - 1));
    for (final c in catatan) {
      final h = DateTime(c.waktu.year, c.waktu.month, c.waktu.day).difference(awal).inDays;
      perHari[h] = c;
    }
    return Column(
      children: [
        const SizedBox(height: Jarak.xl),
        Text('Tren 30 hari', style: t.headlineLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.m),
        Text('Check-in valid $valid dari minimal ${AturanCheckin.minimalValid}',
            style: t.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < AturanCheckin.durasiHari; i++)
              Container(
                width: 24,
                height: 64,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: perHari[i]?.moodId == null ? Warna.permukaan : Warna.mood[perHari[i]!.moodId],
                  border: Border.all(color: Warna.garis, width: 2),
                  borderRadius: BorderRadius.circular(Radius.blok),
                ),
              ),
          ],
        ),
        const SizedBox(height: Jarak.s),
        Text('kiri: 30 hari lalu, kanan: hari ini', style: t.bodyMedium),
        const SizedBox(height: Jarak.xl),
        if (catatan.isEmpty)
          Text('Belum ada check-in.', style: t.bodyLarge)
        else
          for (final c in catatan.reversed.take(6)) _BarisRiwayat(catatan: c),
        const Spacer(),
        _tombol('kembali_tren', 'Kembali', s.kembali, utama: true),
      ],
    );
  }

  Widget _pengaturan(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = s.cuaca;
    final cuaca = c == null ? 'belum ada data' : (c.simulasi ? 'simulasi' : 'nyata (tomorrow.io)');
    final hariPanas = AturanCheckin.hariPanas.join(', ');
    Widget baris(String label, String nilai) => Padding(
          padding: const EdgeInsets.only(top: Jarak.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 380, child: Text(label, style: t.bodyMedium)),
              Expanded(child: Text(nilai, style: t.bodyLarge)),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Jarak.xl),
        Text('Pengaturan', style: t.headlineLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.l),
        // Bisa digulir agar teks panjang (atau huruf besar) tidak memotong tombol Kembali.
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                baris('Fase ukur', '$durasiUkurS detik, tetap diam'),
                baris('Check-in', '${AturanCheckin.durasiHari} hari, minimal ${AturanCheckin.minimalValid} check-in valid'),
                baris('PANAS', 'lima kali, hari ke-$hariPanas'),
                baris('Check-in valid', 'gerbang mutu lulus dan SAM terisi'),
                baris('Broker', s.brokerTersambung ? 'tersambung' : 'terputus'),
                baris('Cuaca', cuaca),
                baris('Riwayat', s.riwayat.berkas == null ? 'di memori saja' : 'berkas lokal'),
                baris('Citra wajah', 'tidak disimpan'),
              ],
            ),
          ),
        ),
        const SizedBox(height: Jarak.l),
        Center(child: _tombol('kembali_pengaturan', 'Kembali', s.kembali, utama: true)),
      ],
    );
  }

  Widget _napas(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Latihan napas', style: t.headlineLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        const _LingkaranNapas(),
        const SizedBox(height: Jarak.xl),
        Text('Tarik napas 4 hitungan, tahan 4, hembuskan 6.', style: t.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xxl),
        _tombol('selesai', 'Selesai', s.kembali, utama: true),
      ],
    );
  }
}

String _alasanGerbang(HasilInferensi h) {
  final r = h.faceTrackedRatio;
  final snr = h.pulseSnrDb;
  final bagian = <String>[
    if (r != null) 'Wajah terlacak ${(r * 100).round()}% waktu.',
    if (snr != null) 'Sinyal denyut lemah.',
  ];
  return [...bagian, 'Hadap ke cermin, jangan bergerak, lalu ulangi.'].join(' ');
}

/// Asal hasil di kartu: model nyata di perangkat, data belum cukup, atau data simulasi.
class _LencanaSumber extends StatelessWidget {
  const _LencanaSumber({required this.sumber});
  final SumberHasil sumber;

  @override
  Widget build(BuildContext context) {
    return switch (sumber) {
      SumberHasil.simulasi => const _LencanaSimulasi(),
      SumberHasil.dataBelumCukup => const _Lencana('Data belum cukup', Warna.sinyalSedang),
      SumberHasil.modelNyata => const _Lencana('Model nyata', Warna.akuisisi),
    };
  }
}

class _BarisRiwayat extends StatelessWidget {
  const _BarisRiwayat({required this.catatan});
  final CatatanCheckin catatan;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = catatan;
    String dua(int v) => v.toString().padLeft(2, '0');
    final tanggal = '${c.waktu.day} ${_namaBulan[c.waktu.month - 1]} ${dua(c.waktu.hour)}.${dua(c.waktu.minute)}';
    final isi = !c.dataCukup
        ? 'data belum cukup'
        : [c.moodLabel ?? '-', if (c.stressLabel != null) c.stressLabel!].join(', ');
    final sam = c.samValence == null ? 'SAM dilewati' : 'SAM ${c.samValence}/${c.samArousal}';
    return Padding(
      padding: const EdgeInsets.only(top: Jarak.s),
      child: Row(
        children: [
          SizedBox(width: 330, child: Text(tanggal, style: t.bodyMedium)),
          Expanded(child: Text(isi, style: t.bodyLarge)),
          Text(c.simulasi ? 'simulasi' : sam, style: t.bodyMedium),
        ],
      ),
    );
  }
}

class _StatusMikrofon extends StatelessWidget {
  const _StatusMikrofon({required this.status});
  final StatusMikrofon status;

  @override
  Widget build(BuildContext context) {
    final dengar = status == StatusMikrofon.mendengarkan;
    final warna = dengar ? Warna.pengukuran : Warna.teksRedup;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(dengar ? Icons.mic : Icons.mic_off, size: SkalaHuruf.keterangan, color: warna),
        const SizedBox(width: Jarak.xs),
        Text(dengar ? 'Mendengarkan' : 'Mikrofon tidak merekam',
            style: TextStyle(fontSize: SkalaHuruf.keterangan, color: warna)),
      ],
    );
  }
}

class _Lencana extends StatelessWidget {
  const _Lencana(this.teks, this.warna, {this.besar = false});
  final String teks;
  final Color warna;
  final bool besar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: besar ? Jarak.l : Jarak.m, vertical: besar ? Jarak.s : Jarak.xs),
      decoration: BoxDecoration(
        border: Border.all(color: warna, width: besar ? 4 : 2),
        borderRadius: BorderRadius.circular(Radius.blok),
      ),
      child: Text(teks,
          style: TextStyle(
              color: warna,
              fontSize: besar ? SkalaHuruf.isi : SkalaHuruf.minimal,
              fontWeight: FontWeight.w700)),
    );
  }
}

/// Lencana simulasi berlatar terisi agar tidak tertukar dengan lencana status lain.
class _LencanaSimulasi extends StatelessWidget {
  const _LencanaSimulasi();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Jarak.m, vertical: Jarak.xs),
      decoration: BoxDecoration(color: Warna.simulasiLatar, borderRadius: BorderRadius.circular(Radius.blok)),
      child: const Text('Data simulasi',
          style: TextStyle(color: Warna.simulasiTeks, fontSize: SkalaHuruf.minimal, fontWeight: FontWeight.w700)),
    );
  }
}

class _KartuCuaca extends StatelessWidget {
  const _KartuCuaca({required this.cuaca, required this.sorot});
  final Cuaca cuaca;
  final bool sorot;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final suhu = cuaca.suhuC;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Jarak.l),
      decoration: BoxDecoration(
        color: Warna.permukaan,
        borderRadius: BorderRadius.circular(Radius.kartu),
        border: Border.all(color: sorot ? Warna.akuisisi : Warna.garis, width: sorot ? 4 : 2),
      ),
      child: Row(
        children: [
          if (suhu != null) ...[
            Text('${suhu.toStringAsFixed(0)}°C', style: t.headlineLarge),
            const SizedBox(width: Jarak.l),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cuaca.kondisi, style: t.bodyLarge),
                if (cuaca.basi) Text('data lama', style: t.bodyMedium),
              ],
            ),
          ),
          // Penanda simulasi hanya di kartu cuaca, bukan lencana global (lihat StatusCermin.simulasi).
          if (cuaca.simulasi) const _Lencana('cuaca simulasi', Warna.simulasiLatar),
        ],
      ),
    );
  }
}

/// Kartu hasil Gambar 3.1: suasana hati, tingkat stres, dan keyakinan. Permukaan gelap
/// dengan strip dan garis tepi berwarna mood (ISU-128).
class _KartuHasil extends StatelessWidget {
  const _KartuHasil({required this.hasil, this.samValence, this.samArousal});
  final HasilInferensi hasil;
  final int? samValence;
  final int? samArousal;

  /// decision_margin bukan peluang (kontrak 3.3), jadi hanya ditampilkan sebagai tingkat.
  static String tingkatKeyakinanMood(double margin) =>
      margin >= 0.5 ? 'tinggi' : (margin >= 0.2 ? 'sedang' : 'rendah');

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final h = hasil;
    final aksen = Warna.mood[h.moodId] ?? Warna.garis;
    final p = h.stressProbability;
    Widget baris(String label, String nilai, {TextStyle? gaya}) => Padding(
          padding: const EdgeInsets.only(top: Jarak.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(width: 340, child: Text(label, style: t.bodyMedium)),
              Expanded(child: Text(nilai, style: gaya ?? t.headlineMedium)),
            ],
          ),
        );
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Warna.permukaan,
        borderRadius: BorderRadius.circular(Radius.kartu),
        border: Border.all(color: aksen, width: 4),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 24, color: aksen),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Jarak.l, Jarak.l, Jarak.l, Jarak.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Suasana hati', style: t.bodyMedium),
                    Text(h.moodLabel, style: t.displayLarge!.copyWith(color: aksen)),
                    baris('Keyakinan mood', tingkatKeyakinanMood(h.decisionMargin)),
                    baris('Tingkat stres', h.stressLabel ?? 'belum tersedia'),
                    baris('Keyakinan stres', p == null ? 'belum tersedia' : '${(p * 100).round()}%'),
                    if (samValence != null && samArousal != null)
                      baris('Laporan diri SAM', 'valence $samValence, arousal $samArousal', gaya: t.bodyLarge),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka({required this.label, required this.nilai});
  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Jarak.m),
      decoration: BoxDecoration(
        color: Warna.permukaan,
        borderRadius: BorderRadius.circular(Radius.kartu),
        border: Border.all(color: Warna.garis, width: 2),
      ),
      child: Column(
        children: [
          Text(nilai, style: t.headlineMedium),
          Text(label, style: t.bodyMedium),
        ],
      ),
    );
  }
}

class _Kursor extends StatelessWidget {
  const _Kursor();

  /// Diameter lingkaran kursor; target pilih di bawahnya minimal targetMinimal (96 px).
  static const diameter = 72.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Warna.akuisisi, width: 4),
      ),
    );
  }
}

/// Detak satu detik untuk jam dan hitung mundur. Timer dibatalkan saat widget dilepas.
mixin _Detak<T extends StatefulWidget> on State<T> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}

class _Jam extends StatefulWidget {
  const _Jam({required this.status});
  final StatusCermin status;

  @override
  State<_Jam> createState() => _JamState();
}

class _JamState extends State<_Jam> with _Detak {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final w = widget.status.sekarang();
    String dua(int v) => v.toString().padLeft(2, '0');
    return Column(
      children: [
        Text('${dua(w.hour)}.${dua(w.minute)}',
            style: t.displayLarge!.copyWith(fontSize: SkalaHuruf.angkaBesar)),
        Text('${_namaHari[w.weekday - 1]}, ${w.day} ${_namaBulan[w.month - 1]} ${w.year}',
            style: t.headlineMedium!.copyWith(color: Warna.teksRedup)),
      ],
    );
  }
}

class _HitungMundur extends StatefulWidget {
  const _HitungMundur({required this.status});
  final StatusCermin status;

  @override
  State<_HitungMundur> createState() => _HitungMundurState();
}

class _HitungMundurState extends State<_HitungMundur> with _Detak {
  @override
  Widget build(BuildContext context) {
    final mulai = widget.status.mulaiUkurPada ?? widget.status.sekarang();
    final lewat = widget.status.sekarang().difference(mulai).inSeconds;
    final sisa = math.max(0, durasiUkurS - lewat);
    return Text(
      sisa > 0 ? '$sisa' : 'Menunggu hasil',
      style: Theme.of(context)
          .textTheme
          .displayLarge!
          .copyWith(fontSize: sisa > 0 ? SkalaHuruf.angkaBesar : SkalaHuruf.judul),
    );
  }
}

/// Progress fase ukur 0..1 dari waktu mulai dan durasiUkurS.
class _ProgressUkur extends StatefulWidget {
  const _ProgressUkur({required this.status});
  final StatusCermin status;

  @override
  State<_ProgressUkur> createState() => _ProgressUkurState();
}

class _ProgressUkurState extends State<_ProgressUkur> with _Detak {
  @override
  Widget build(BuildContext context) {
    final mulai = widget.status.mulaiUkurPada ?? widget.status.sekarang();
    final lewat = widget.status.sekarang().difference(mulai).inMilliseconds / 1000.0;
    final f = (lewat / durasiUkurS).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radius.blok),
      child: SizedBox(
        width: 720,
        height: 24,
        child: LinearProgressIndicator(
          value: f,
          backgroundColor: Warna.garis,
          valueColor: const AlwaysStoppedAnimation(Warna.pengukuran),
        ),
      ),
    );
  }
}

/// Lingkaran membesar 4 s, tetap 4 s, mengecil 6 s. Perubahan halus tanpa kedip.
class _LingkaranNapas extends StatefulWidget {
  const _LingkaranNapas();

  @override
  State<_LingkaranNapas> createState() => _LingkaranNapasState();
}

class _LingkaranNapasState extends State<_LingkaranNapas> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _skala(double f) {
    final t = f * 14;
    if (t < 4) return Curves.easeInOut.transform(t / 4);
    if (t < 8) return 1;
    return 1 - Curves.easeInOut.transform((t - 8) / 6);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final d = 240 + 240 * _skala(_c.value);
        return SizedBox(
          width: 480,
          height: 480,
          child: Center(
            child: Container(
              width: d,
              height: d,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Warna.pengukuran, width: 4),
              ),
            ),
          ),
        );
      },
    );
  }
}
