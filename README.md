<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/banner-dark.png">
  <img alt="Interface-App: tampilan cermin dan aplikasi pendamping MoodIn dengan Flutter, Proposal Tugas Akhir (Pra-TA)." src=".github/readme/banner-light.png" width="100%">
</picture>

<p align="center">
  <a href="#dua-aplikasi-satu-basis-kode">Dua aplikasi</a> ·
  <a href="#desain-awal-era-gemastik">Desain awal</a> ·
  <a href="#rencana">Rencana</a> ·
  <a href="#prinsip-tampilan">Prinsip tampilan</a> ·
  <a href="#aset">Aset</a>
</p>

Repositori ini berisi "wajah" MoodIn: semua yang dilihat dan disentuh pengguna. Antarmuka menerima hasil pemeriksaan berupa angka lewat MQTT di jaringan lokal, lalu menampilkannya sebagai kategori suasana hati, tingkat stres, dan tanda vital pendukung. Antarmuka tidak pernah menerima citra wajah.

Repositori ini menggantikan [Interface-Display](https://github.com/MoodInBME/Interface-Display) (PySide6 + QML), yang sudah diarsipkan, dan merupakan bagian dari proyek [MoodIn](https://github.com/MoodInBME/MoodIn-master) yang saat ini dikembangkan sebagai Proposal Tugas Akhir (Pra-TA).

<p>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-UI-02569B?style=flat-square&logo=flutter&logoColor=white">
  <img alt="Tahap Pra-TA" src="https://img.shields.io/badge/tahap-Pra--TA%20%28proposal%29-FF9898?style=flat-square">
  <img alt="Milestone M3, persiapan" src="https://img.shields.io/badge/milestone-M3%20%28persiapan%29-6B7A8C?style=flat-square">
</p>

> [!NOTE]
> **Status (13 Des 2026):** tampilan cermin punya layar standby (jam, cuaca), beranda, pengukuran 120 detik (hitung mundur, progress, lencana kualitas sinyal), SAM lewat gestur (valence lalu arousal, 1 sampai 9), hasil (mood, keyakinan mood, tingkat stres, SAM, lencana Model nyata, Data belum cukup, atau Data simulasi), tren 30 hari, pengaturan, dan latihan napas. Dibangun di Jetson pada 3 Des 2026; layar baru sesi 19 baru diuji di laptop (`flutter test`), uji di Jetson mengikuti runbook Hardware-Connections bagian 15. Aplikasi pendamping Android belum dimulai.

## Dua aplikasi, satu basis kode

<table>
  <tr>
    <td width="50%" valign="top">
      <img src=".github/readme/ikon/ui-cermin.png" width="40" alt=""><br>
      <b>Tampilan cermin</b><br>
      Berjalan di NVIDIA Jetson Orin Nano Super (Linux) dan tampil di balik cermin dua arah. Menyapa pengguna, meminta persetujuan, memandu pengukuran singkat, lalu menampilkan hasil.
    </td>
    <td width="50%" valign="top">
      <img src=".github/readme/ikon/ui-pendamping.png" width="40" alt=""><br>
      <b>Aplikasi pendamping</b><br>
      Aplikasi Android untuk akun, riwayat, dan pengaturan. Pengguna dapat melihat tren hasil pemeriksaan harian dan mingguan.
    </td>
  </tr>
</table>

Keduanya dibangun dengan Flutter supaya tema, komponen, dan model pesan cukup ditulis sekali lalu dipakai bersama.

## Menjalankan tampilan cermin

Tampilan cermin membaca topik kontrak IPC 2.1.0 (inferensi, kualitas sinyal, gestur, suara, cuaca), termasuk field opsional usulan 2.2.0 untuk gerbang mutu (ADR-18) dan mengirim `moodin/ui/command` serta `moodin/voice/request`. Lencana **Simulasi** tampil bila aplikasi berjalan tanpa broker atau bila pesan yang diterima bertanda simulasi.

```powershell
flutter pub get
flutter test
# Tanpa broker, data dari simulator di dalam aplikasi:
flutter run -d windows --dart-define=MOODIN_SIMULASI=true
# Dengan mosquitto lokal dan layanan Software-Architecture (python -m layanan.gestur --kamera sim, dst.):
flutter run -d windows --dart-define=MOODIN_BROKER=localhost:1883
```

Di Jetson, bangun sekali dengan `flutter build linux --release`, lalu jalankan `./build/linux/arm64/release/bundle/moodin_cermin` (lihat [runbook Jetson](https://github.com/MoodInBME/Hardware-Connections/blob/main/docs/runbook-jetson.md) bagian 9). Kredensial broker dibaca dari variabel lingkungan `MOODIN_MQTT_USER` dan `MOODIN_MQTT_PASS`.

| Masukan | Arti di layar |
| --- | --- |
| `gesture/event` `pointer` | kursor lingkaran mengikuti telunjuk |
| `gesture/event` `select` | menekan tombol di bawah kursor |
| `gesture/event` `back` | kembali ke beranda |
| `gesture/event` di standby | bangun ke beranda dan kirim `ui/command` `wake` (tidak memilih tombol) |
| `weather/current` payload kosong | hapus kartu cuaca (pesan retained dihapus layanan cuaca) |
| `voice/event` | `mulai_sesi`, `lihat_hasil`, `kembali`, `cuaca`, `latihan_napas` |
| `signal/quality` | lencana sinyal; terputus bila tidak ada pesan lebih dari 5 detik |
| `inference/result` | label suasana hati, detak jantung, HRV, lencana Model nyata atau Data simulasi; `quality_passed` false menampilkan "Data belum cukup, ulangi"; `decision_margin` tidak ditampilkan |

Tidak ada layar foto atau pendaftaran wajah.

## Desain awal (era GEMASTIK)

Tangkapan layar berikut berasal dari desain Figma era GEMASTIK dan menjadi titik awal desain tahap Pra-TA. **Ini bukan desain final.** Label, angka, dan alur akan disesuaikan; angka pada layar hanyalah contoh.

<table>
  <tr>
    <td align="center" width="25%"><img src=".github/readme/galeri/layar-splash.png" width="180" alt="Layar pembuka MoodIn dengan logo dan tulisan Personal Wellness Coach."></td>
    <td align="center" width="25%"><img src=".github/readme/galeri/layar-hasil-rileks.png" width="180" alt="Layar Deteksi Mood dengan hasil Rileks, detak jantung 70 BPM, dan laju napas 19 RPM sebagai angka contoh."></td>
    <td align="center" width="25%"><img src=".github/readme/galeri/layar-hasil-stres.png" width="180" alt="Layar Deteksi Mood dengan label era GEMASTIK Stres, detak jantung 68 BPM, dan laju napas 20 RPM sebagai angka contoh."></td>
    <td align="center" width="25%"><img src=".github/readme/galeri/layar-tren-7-hari.png" width="180" alt="Layar Tren 7 Hari berisi grafik detak jantung dan laju napas harian dengan angka contoh."></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Layar pembuka</b></sub></td>
    <td align="center"><sub><b>Hasil pemeriksaan</b><br>contoh: Rileks</sub></td>
    <td align="center"><sub><b>Hasil pemeriksaan</b><br>label era GEMASTIK</sub></td>
    <td align="center"><sub><b>Tren 7 hari</b><br>di aplikasi</sub></td>
  </tr>
</table>

## Rencana

1. **Uji di Jetson**: _build_ Linux arm64 dan tampilan potret sudah berjalan (3 Des 2026). Yang tersisa: satu sesi lengkap dengan hasil dari model nyata, serta pemakaian CPU dan RAM saat Flutter dan layanan inferensi berjalan bersamaan.
2. **Kerangka monorepo** (rencana, dapat berubah):

   ```text
   Interface-App/
   ├── apps/
   │   ├── mirror/            tampilan cermin (Linux, Jetson)
   │   └── companion/         aplikasi pendamping (Android)
   └── packages/
       ├── moodin_contracts/  model pesan MQTT sesuai kontrak pesan v2
       └── moodin_ui/         tema, komponen, dan aset bersama
   ```

3. **Layar dari desain Figma.** Berkas Figma tidak dipublikasikan; hanya tangkapan layar terpilih yang ditampilkan di atas.
4. **Kontrak pesan**: klien sudah mengikuti kontrak 2.1.0; field tingkat stres dan gerbang mutu (2.2.0, ADR-18) menunggu keputusan.

## Prinsip tampilan

Prinsip berikut dibawa dari Interface-Display dan tetap berlaku untuk desain baru.

<table>
  <tr>
    <td width="33%" valign="top">
      <img src=".github/readme/ikon/ui-tanpa-basi.png" width="36" alt=""><br>
      <b>Tanpa angka basi</b><br>
      Tidak menampilkan angka lama atau hasil dari window pengukuran yang belum penuh; tampilkan indikator kemajuan.
    </td>
    <td width="33%" valign="top">
      <img src=".github/readme/ikon/ui-demo.png" width="36" alt=""><br>
      <b>Mode demo terlihat jelas</b><br>
      Mode demo atau simulasi selalu diberi penanda yang terlihat.
    </td>
    <td width="33%" valign="top">
      <img src=".github/readme/ikon/prinsip-tanpa-citra.png" width="36" alt=""><br>
      <b>Angka, bukan gambar</b><br>
      Antarmuka tidak pernah menerima citra wajah; hanya nilai numerik.
    </td>
  </tr>
</table>

## Aset

<img src=".github/readme/ikon/ui-desain.png" width="40" align="right" alt="">

Aset visual era GEMASTIK yang dipakai ulang, seperti logo, maskot, dan ikon suasana hati, disalin dari Interface-Display atau dari berkas Figma tim. Asal setiap aset dicatat di `CHANGELOG.md` saat disalin. Gambar untuk README ini ada di [`.github/readme/`](.github/readme/) beserta [kreditnya](.github/readme/KREDIT.md).

## Lisensi

Belum ditetapkan; menunggu keputusan bersama calon dosen pembimbing.

---

<div align="center">
<sub>
Departemen Teknik Biomedik · Fakultas Teknologi Elektro dan Informatika Cerdas (FTEIC)<br>
Institut Teknologi Sepuluh Nopember · Surabaya, Indonesia
</sub>
<br><br>
<sub>Ikon antarmuka: <a href="https://tabler.io/icons">Tabler Icons</a> (MIT). Logo, maskot, ikon suasana hati, dan tangkapan layar: desain tim MoodIn era GEMASTIK.</sub>
</div>
