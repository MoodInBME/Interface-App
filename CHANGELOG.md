# Changelog — Interface-App

Perubahan penting pada repo ini dicatat di sini. Perubahan yang berdampak ke repo lain ditandai **[lintas repo]**.

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/).

## [Unreleased]

### Ditambahkan

- Token desain Spesifikasi UI MoodIn v1 di `lib/ui/tema.dart` (warna cermin, status, mood; skala huruf 28 sampai 96 px; jarak dan radius) dan tata letak layar beranda, ukur, hasil, napas pada kanvas 1080 x 1920: jam dan tanggal, kartu cuaca, hitung mundur fase ukur, lencana sinyal besar, kartu mood berwarna, lingkaran napas tanpa kedip. Lencana simulasi kini berlatar terisi. `test/tangkapan_test.dart` membuat tangkapan layar mode simulasi.
- Kerangka tampilan cermin Flutter (`lib/`, `test/`, `pubspec.yaml`): layar beranda, ukur, hasil, dan latihan napas; lencana simulasi, broker, dan kualitas sinyal; kursor gestur; sumber MQTT dan simulator di dalam aplikasi. Membaca kontrak IPC 2.1.0. **[lintas repo]** ADR-17 dan kontrak 2.1.0 di MoodIn-master; layanan gestur, suara, dan cuaca di Software-Architecture.
- `README.md` berisi tujuan, rencana milestone M3, dan prinsip tampilan.
- `.gitignore` untuk proyek Flutter/Dart dan berkas rahasia.
- `CHANGELOG.md`.
- `.github/readme/`: gambar README beserta `KREDIT.md` (Fase B2). **[lintas repo]** Bagian dari Fase B2 di semua repo.
  - `galeri/layar-splash.png`, `layar-hasil-rileks.png`, `layar-hasil-stres.png`, dan `layar-tren-7-hari.png` berasal dari ekspor Figma era GEMASTIK (`02-Splash-Logo`, `25-Deteksi-Hasil-Ceria`, `07-Deteksi-Hasil-Stres`, `08-Tren-7Hari`), diberi bingkai ponsel.
  - Maskot di banner berasal dari berkas Figma tim (halaman "logo & elements"); logo diekstrak dari `02-Splash-Logo.svg`.

### Diubah

- `README.md` ditata ulang (Fase B2): banner terang/gelap, kartu dua aplikasi, galeri desain awal era GEMASTIK, dan prinsip tampilan dengan ikon. Istilah diselaraskan dengan tahap Proposal Tugas Akhir (Pra-TA); "kontrak versi TA" menjadi "kontrak pesan v2".
- `.gitignore` (Fase C1): pola folder data partisipan dan rekaman uji. **[lintas repo]** Pola yang sama ditambahkan di semua repo aktif (ADR-14 di MoodIn-master).

## Riwayat

- 27 Okt 2026: repo dibuat sebagai pengganti Interface-Display (ADR-11 di MoodIn-master).
