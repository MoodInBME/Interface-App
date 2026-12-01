// Layar cermin: beranda, ukur, hasil, napas, ditambah lencana status dan kursor gestur.
// Tidak ada layar foto atau pendaftaran wajah (ISU-055, ADR-14).

import 'dart:async';

import 'package:flutter/material.dart';

import '../status/status_cermin.dart';
import 'tema.dart';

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

  /// Posisi kursor [0, 1] ke tombol di bawahnya, lewat kotak render tiap tombol.
  Object? _cariTarget(Offset posisi) {
    final akar = _akar.currentContext?.findRenderObject() as RenderBox?;
    if (akar == null) return null;
    final titik = akar.localToGlobal(
      Offset(posisi.dx * akar.size.width, posisi.dy * akar.size.height),
    );
    for (final e in _kunci.entries) {
      final kotak = e.value.currentContext?.findRenderObject() as RenderBox?;
      if (kotak == null || !kotak.attached) continue;
      final asal = kotak.localToGlobal(Offset.zero);
      if ((asal & kotak.size).contains(titik)) return e.key;
    }
    return null;
  }

  Widget _tombol(String id, String label, VoidCallback aksi, {bool utama = false, IconData? ikon}) {
    final kunci = _kunci.putIfAbsent(id, GlobalKey.new);
    s.target[id] = aksi;
    final isi = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ikon != null) ...[Icon(ikon, size: 26), const SizedBox(width: 10)],
        Text(label),
      ],
    );
    const pad = EdgeInsets.symmetric(horizontal: 28, vertical: 18);
    return Padding(
      key: kunci,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: utama
          ? FilledButton(onPressed: aksi, style: FilledButton.styleFrom(padding: pad), child: isi)
          : OutlinedButton(
              onPressed: aksi,
              style: OutlinedButton.styleFrom(
                padding: pad,
                foregroundColor: Warna.teks,
                side: const BorderSide(color: Warna.garis, width: 1.5),
              ),
              child: isi,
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
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, batas) => Stack(
                key: _akar,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _bilahStatus(context),
                            Expanded(child: Center(child: SingleChildScrollView(child: isi))),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (s.kursor != null)
                    Positioned(
                      left: s.kursor!.dx * batas.maxWidth - 14,
                      top: s.kursor!.dy * batas.maxHeight - 14,
                      child: const IgnorePointer(child: _Kursor()),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _bilahStatus(BuildContext context) {
    final lencana = <Widget>[
      if (s.simulasi) const _Lencana('Simulasi', Warna.peringatan),
      if (!s.simulasi && !s.brokerTersambung) const _Lencana('Broker terputus', Warna.peringatan),
      if (s.layar == Layar.ukur) _lencanaSinyal(),
    ];
    return Row(
      children: [
        const _Jam(),
        const SizedBox(width: 16),
        // Lencana boleh turun ke baris kedua di layar sempit, tidak meluap.
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: lencana,
          ),
        ),
      ],
    );
  }

  Widget _lencanaSinyal() {
    return switch (s.statusSinyal) {
      StatusSinyal.menunggu => const _Lencana('Menunggu sinyal', Warna.teksRedup),
      StatusSinyal.baik => const _Lencana('Sinyal baik', Warna.baik),
      StatusSinyal.kurang => const _Lencana('Sinyal kurang', Warna.peringatan),
      StatusSinyal.terputus => const _Lencana('Sinyal terputus', Warna.peringatan),
    };
  }

  Widget _beranda(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = s.cuaca;
    return Column(
      children: [
        Text('Selamat datang', style: t.displayMedium, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        if (c != null)
          Text(
            [
              if (c.suhuC != null) '${c.suhuC!.toStringAsFixed(0)}°C',
              c.kondisi,
              if (c.basi) 'data lama',
            ].join(' · '),
            style: s.sorotCuaca ? t.headlineMedium : t.bodyLarge,
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 40),
        _tombol('mulai', 'Mulai pemeriksaan', s.mulaiSesi, utama: true),
        _tombol('napas', 'Latihan napas', s.bukaNapas),
        _tombol('suara', 'Perintah suara', s.dengar, ikon: Icons.mic_none),
        const SizedBox(height: 16),
        Text('Arahkan telunjuk ke tombol, lalu cubit untuk memilih.',
            style: t.bodyMedium, textAlign: TextAlign.center),
      ],
    );
  }

  Widget _ukur(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pesan = switch (s.statusSinyal) {
      StatusSinyal.kurang => 'Wajah kurang terlihat. Hadap ke cermin dan tetap diam.',
      StatusSinyal.terputus => 'Sinyal terhenti. Pastikan wajah terlihat kamera.',
      _ => 'Hadap ke cermin dan tetap diam.',
    };
    return Column(
      children: [
        Text('Sedang mengukur', style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Text(pesan, style: t.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: 32),
        const SizedBox(width: 56, height: 56, child: CircularProgressIndicator(strokeWidth: 3)),
        const SizedBox(height: 40),
        _tombol('batal', 'Batal', s.kembali),
      ],
    );
  }

  Widget _hasil(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final h = s.hasil;
    if (h == null) {
      return Text('Belum ada hasil.', style: t.bodyLarge, textAlign: TextAlign.center);
    }
    String angka(double? v, String satuan) =>
        h.physioUsed && v != null ? '${v.toStringAsFixed(0)} $satuan' : 'tidak tersedia';
    return Column(
      children: [
        Text('Suasana hati', style: t.bodyMedium, textAlign: TextAlign.center),
        Text(h.moodLabel, style: t.displayMedium, textAlign: TextAlign.center),
        const SizedBox(height: 28),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 40,
          runSpacing: 16,
          children: [
            _Angka(label: 'Detak jantung', nilai: angka(h.heartRateBpm, 'bpm')),
            _Angka(label: 'HRV (RMSSD)', nilai: angka(h.hrvMs, 'ms')),
          ],
        ),
        const SizedBox(height: 24),
        Text('Hasil ini bukan diagnosis medis.', style: t.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: 32),
        _tombol('kembali', 'Kembali', s.kembali, utama: true),
        _tombol('napas_hasil', 'Latihan napas', s.bukaNapas),
      ],
    );
  }

  Widget _napas(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Text('Latihan napas', style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Text('Tarik napas 4 hitungan, tahan 4, hembuskan 6. Ulangi lima kali.',
            style: t.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: 40),
        _tombol('selesai', 'Selesai', s.kembali, utama: true),
      ],
    );
  }
}

class _Lencana extends StatelessWidget {
  const _Lencana(this.teks, this.warna);
  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: warna, width: 1.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(teks, style: TextStyle(color: warna, fontSize: 16, fontWeight: FontWeight.w600)),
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
    return Column(
      children: [
        Text(nilai, style: t.headlineMedium),
        Text(label, style: t.bodyMedium),
      ],
    );
  }
}

class _Kursor extends StatelessWidget {
  const _Kursor();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Warna.aksen, width: 3),
      ),
    );
  }
}

class _Jam extends StatefulWidget {
  const _Jam();

  @override
  State<_Jam> createState() => _JamState();
}

class _JamState extends State<_Jam> {
  late final Timer _timer;
  DateTime _t = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => setState(() => _t = DateTime.now()));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      '${_t.hour.toString().padLeft(2, '0')}.${_t.minute.toString().padLeft(2, '0')}',
      style: Theme.of(context).textTheme.titleLarge,
    );
  }
}
