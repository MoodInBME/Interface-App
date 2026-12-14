# Changelog — Interface-App

Perubahan penting pada repo ini dicatat di sini. Perubahan yang berdampak ke repo lain ditandai **[lintas repo]**.

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/).

## [Unreleased]

### Diubah

- Sesi 20 **[lintas repo]**: kontrak 2.2.0 untuk semua pesan keluar. Ambang SNR badge sinyal -3 dB (sama dengan gerbang mutu layanan inferensi). Status sinyal membedakan wajah tidak terlihat, sinyal masih dikumpulkan, dan sinyal denyut lemah.

### Diperbaiki

- Sesi 19: lencana global "Data simulasi" tidak lagi dipicu pesan cuaca atau suara simulasi. Satu pesan cuaca simulasi yang di-retain broker dulu menandai seluruh layar sebagai simulasi, termasuk hasil dari model nyata (log Jetson 7 Des, J8). Sekarang lencana global hanya untuk sumber simulasi di aplikasi atau hasil bertanda `simulated`; cuaca simulasi ditandai di kartunya.

### Ditambahkan

- Sesi 19: layar standby (jam besar, cuaca; tangan, sentuhan, atau suara membangunkan dan mengirim `wake`), SAM lewat gestur sesudah hasil yang lolos gerbang mutu, tren 30 hari (titik per hari berwarna mood, jumlah check-in valid dari minimal 15), pengaturan (fase ukur 120 detik, check-in 30 hari, PANAS lima kali, status broker dan cuaca), progress fase ukur, keyakinan mood bertingkat dari `decision_margin`, lencana hasil tiga keadaan, riwayat check-in `lib/data/riwayat.dart` (memori, atau berkas lokal lewat `MOODIN_RIWAYAT`), kembali ke standby setelah 90 detik diam. **[lintas repo]** Software-Architecture layanan suara membaca `wake`; MoodIn-master kontrak perintah `wake`.
- Token desain Spesifikasi UI MoodIn v1 di `lib/ui/tema.dart` (warna cermin, status, mood; skala huruf 28 sampai 96 px; jarak dan radius) dan tata letak layar beranda, ukur, hasil, napas pada kanvas 1080 x 1920: jam dan tanggal, kartu cuaca, hitung mundur fase ukur, lencana sinyal besar, kartu mood berwarna, lingkaran napas tanpa kedip. Lencana simulasi kini berlatar terisi. `test/tangkapan_test.dart` membuat tangkapan layar mode simulasi.
- Kerangka tampilan cermin Flutter (`lib/`, `test/`, `pubspec.yaml`): layar beranda, ukur, hasil, dan latihan napas; lencana simulasi, broker, dan kualitas sinyal; kursor gestur; sumber MQTT dan simulator di dalam aplikasi. Membaca kontrak IPC 2.1.0. **[lintas repo]** ADR-17 dan kontrak 2.1.0 di MoodIn-master; layanan gestur, suara, dan cuaca di Software-Architecture.
- `README.md` berisi tujuan, rencana milestone M3, dan prinsip tampilan.
- `.gitignore` untuk proyek Flutter/Dart dan berkas rahasia.
- `CHANGELOG.md`.
- `.github/readme/`: gambar README beserta `KREDIT.md` (Fase B2). **[lintas repo]** Bagian dari Fase B2 di semua repo.
  - `galeri/layar-splash.png`, `layar-hasil-rileks.png`, `layar-hasil-stres.png`, dan `layar-tren-7-hari.png` berasal dari ekspor Figma era GEMASTIK (`02-Splash-Logo`, `25-Deteksi-Hasil-Ceria`, `07-Deteksi-Hasil-Stres`, `08-Tren-7Hari`), diberi bingkai ponsel.
  - Maskot di banner berasal dari berkas Figma tim (halaman "logo & elements"); logo diekstrak dari `02-Splash-Logo.svg`.

### Diubah

- `.gitattributes`: `* text=auto eol=lf`, skrip Windows `eol=crlf`, gambar dan ikon biner. README memakai istilah window.
- `README.md`: status 7 Desember (build Linux arm64 dan tampilan potret di Jetson berjalan dengan data simulasi), cara menjalankan di Jetson, gerbang mutu dan lencana sumber di tabel masukan. **[lintas repo]** Hardware-Connections runbook Jetson bagian 9 dan 14.
- Halaman uji pendahuluan: lencana sumber "Model nyata" atau "Data simulasi" di kartu hasil; gerbang mutu (usulan kontrak 2.2.0) menampilkan "Data belum cukup, ulangi" tanpa kategori bila `quality_passed` false; status mikrofon di beranda (audio tidak pernah sampai ke UI); kartu cuaca juga tampil selama fase ukur. Uji widget untuk navigasi gestur, status mikrofon, cuaca, dan kartu hasil model nyata. **[lintas repo]** Software-Architecture `layanan/inferensi.py`; MoodIn-master ADR-18.
- Tampilan cermin untuk 32 inci dari 0,5 sampai 1 m: skala huruf `SkalaHuruf` di `lib/ui/tema.dart` (teks minimal 36 px), target pilih minimal 96 px, kursor 72 px. Kartu hasil gelap beraksen warna mood menggantikan kartu pastel (ISU-128) dan memuat suasana hati, tingkat stres, dan keyakinan stres; field stres mengikuti usulan kontrak 2.2.0 (ADR-18) dan hanya diisi sumber simulasi. Label HRV ditulis RMSSD. Jendela Windows dan Linux dibuka potret 1080 x 1920, atau lebih kecil dengan rasio 9:16 bila area kerja monitor tidak cukup. **[lintas repo]** MoodIn-master ADR-18.
- `README.md` ditata ulang (Fase B2): banner terang/gelap, kartu dua aplikasi, galeri desain awal era GEMASTIK, dan prinsip tampilan dengan ikon. Istilah diselaraskan dengan tahap Proposal Tugas Akhir (Pra-TA); "kontrak versi TA" menjadi "kontrak pesan v2".
- `.gitignore` (Fase C1): pola folder data partisipan dan rekaman uji. **[lintas repo]** Pola yang sama ditambahkan di semua repo aktif (ADR-14 di MoodIn-master).

## Riwayat

- 27 Okt 2026: repo dibuat sebagai pengganti Interface-Display (ADR-11 di MoodIn-master).
