// Layar cermin: beranda, ukur, hasil, napas, ditambah lencana status dan kursor gestur.
// Tata letak mengikuti Spesifikasi UI MoodIn v1 bagian 5 pada kanvas 1080 x 1920 yang
// diskalakan ke layar. Tidak ada layar foto, pendaftaran wajah, atau pratinjau kamera
// (ISU-055, ADR-14): pengguna sudah melihat pantulannya sendiri di cermin.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../kontrak/kontrak.dart';
import '../status/status_cermin.dart';
import 'tema.dart';

/// Lama fase ukur yang ditampilkan sebagai hitung mundur. Mengikuti fase_ukur di config
/// Software-Architecture (60 s); belum dikirim lewat kontrak, jadi diset saat build.
const durasiUkurS = int.fromEnvironment('MOODIN_DURASI_UKUR_S', defaultValue: 60);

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

  StatusCermin get s => widget.status;

  @override
  void initState() {
    super.initState();
    s.cariTarget = _cariTarget;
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

  Widget _tombol(String id, String label, VoidCallback aksi, {bool utama = false, IconData? ikon}) {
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
        width: 720,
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
          Layar.beranda => _beranda(context),
          Layar.ukur => _ukur(context),
          Layar.hasil => _hasil(context),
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
      StatusSinyal.terputus => ('Sinyal terputus', Warna.terputus),
    };
    return _Lencana(teks, warna, besar: besar);
  }

  Widget _beranda(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = s.cuaca;
    return Column(
      children: [
        const SizedBox(height: Jarak.xxl),
        _Jam(status: s),
        const SizedBox(height: Jarak.xxl),
        Text('Selamat datang', style: t.headlineMedium, textAlign: TextAlign.center),
        const Spacer(),
        _tombol('mulai', 'Mulai pemeriksaan', s.mulaiSesi, utama: true),
        _tombol('napas', 'Latihan napas', s.bukaNapas),
        _tombol('suara', 'Perintah suara', s.dengar, ikon: Icons.mic_none),
        _StatusMikrofon(status: s.mikrofon),
        const SizedBox(height: Jarak.m),
        Text('Arahkan telunjuk ke tombol, lalu cubit untuk memilih.',
            style: t.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        if (c != null) _KartuCuaca(suhu: c.suhuC, kondisi: c.kondisi, basi: c.basi, sorot: s.sorotCuaca),
      ],
    );
  }

  Widget _ukur(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pesan = switch (s.statusSinyal) {
      StatusSinyal.kurang => 'Wajah kurang terlihat. Hadap ke cermin.',
      StatusSinyal.terputus => 'Sinyal terhenti. Pastikan wajah terlihat kamera.',
      _ => 'Tetap diam dan jangan bicara.',
    };
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Sedang mengukur', style: t.headlineLarge, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        _HitungMundur(status: s),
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
          _KartuCuaca(suhu: s.cuaca!.suhuC, kondisi: s.cuaca!.kondisi, basi: s.cuaca!.basi, sorot: false),
        ],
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
          _LencanaSumber(simulasi: h.simulated),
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LencanaSumber(simulasi: h.simulated),
        const SizedBox(height: Jarak.m),
        _KartuHasil(hasil: h),
        const SizedBox(height: Jarak.xl),
        Row(
          children: [
            Expanded(child: _Angka(label: 'Detak jantung', nilai: angka(h.heartRateBpm, 'bpm'))),
            const SizedBox(width: Jarak.m),
            // hrv_ms di kontrak adalah RMSSD; nama fitur ditulis apa adanya.
            Expanded(child: _Angka(label: 'RMSSD', nilai: angka(h.hrvMs, 'ms'))),
          ],
        ),
        const SizedBox(height: Jarak.xl),
        Text('Hasil ini bukan diagnosis medis.', style: t.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: Jarak.xl),
        _tombol('kembali', 'Kembali', s.kembali, utama: true),
        _tombol('napas_hasil', 'Latihan napas', s.bukaNapas),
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

/// Asal hasil di kartu: model nyata di perangkat, atau data simulasi.
class _LencanaSumber extends StatelessWidget {
  const _LencanaSumber({required this.simulasi});
  final bool simulasi;

  @override
  Widget build(BuildContext context) {
    return simulasi ? const _LencanaSimulasi() : const _Lencana('Model nyata', Warna.akuisisi);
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
  const _KartuCuaca({required this.suhu, required this.kondisi, required this.basi, required this.sorot});
  final double? suhu;
  final String kondisi;
  final bool basi;
  final bool sorot;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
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
            Text('${suhu!.toStringAsFixed(0)}°C', style: t.headlineLarge),
            const SizedBox(width: Jarak.l),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kondisi, style: t.bodyLarge),
                if (basi) Text('data lama', style: t.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu hasil Gambar 3.1: suasana hati, tingkat stres, dan keyakinan. Permukaan gelap
/// dengan strip dan garis tepi berwarna mood (ISU-128).
class _KartuHasil extends StatelessWidget {
  const _KartuHasil({required this.hasil});
  final HasilInferensi hasil;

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
                    baris('Tingkat stres', h.stressLabel ?? 'belum tersedia'),
                    baris('Keyakinan stres', p == null ? 'belum tersedia' : '${(p * 100).round()}%'),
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
        Text('${dua(w.hour)}.${dua(w.minute)}', style: t.displayLarge),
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
