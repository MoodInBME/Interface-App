// Token desain cermin dari Spesifikasi UI MoodIn v1 (Project Pra-TA, 1 Des 2026, versi token
// 1.0.0). Latar hitam bukan pilihan gaya: di balik cermin dua arah, piksel hitam tidak
// memancarkan cahaya sehingga bagian itu tetap terlihat sebagai cermin.
//
// Ukuran di sini dalam piksel kanvas 1080 x 1920; KanvasCermin menskalakan kanvas ke layar.

import 'package:flutter/material.dart';

abstract final class Kanvas {
  static const lebar = 1080.0;
  static const tinggi = 1920.0;
  static const tepiAman = 64.0;
  static const tinggiPitaAtas = 72.0;
}

abstract final class Warna {
  static const latar = Color(0xFF000000);
  static const permukaan = Color(0xFF0E1116);
  static const garis = Color(0xFF2A313B);
  static const teks = Color(0xFFF5F7FA);
  static const teksRedup = Color(0xFFA9B4C2);

  static const akuisisi = Color(0xFF2978D5);
  static const pengukuran = Color(0xFF19836D);
  static const luaran = Color(0xFFB75A1D);

  static const sinyalBaik = Color(0xFF19836D);
  static const sinyalSedang = Color(0xFFC98A00);
  static const sinyalBuruk = Color(0xFFC0392B);
  static const terputus = Color(0xFF6B7C93);
  static const simulasiLatar = Color(0xFFE0A100);
  static const simulasiTeks = Color(0xFF000000);

  /// Warna aksen per mood_id kontrak (0 Ceria, 1 Cemas, 2 Tertekan, 3 Rileks, 4 Netral),
  /// rona yang sama dengan kuadran Gambar 3.1 naskah. Dipakai hanya untuk garis tepi dan
  /// strip kartu di atas permukaan gelap (ISU-128): blok pastel terang memancarkan cahaya
  /// di balik cermin dua arah dan menutupi pantulan wajah.
  static const mood = <int, Color>{
    0: Color(0xFF6CC283),
    1: Color(0xFFE57A8A),
    2: Color(0xFF6FA3DD),
    3: Color(0xFFF0A35E),
    4: Color(0xFFE8CC4A),
  };
}

/// Skala huruf untuk cermin 32 inci potret (1080 x 1920, tinggi layar sekitar 70,8 cm, jadi
/// 1 px kanvas sekitar 0,37 mm) yang dibaca dari 0,5 sampai 1 m lewat kaca cermin dua arah.
///
/// Tinggi huruf kapital kira-kira 0,72 x ukuran huruf. Ukuran 36 px memberi huruf kapital
/// sekitar 9,6 mm, atau 33 menit busur pada 1 m; ini batas bawah semua teks di layar.
/// Ambangnya dibuat lebih besar dari batas umum layar kerja (sekitar 20 menit busur) karena
/// kaca cermin dua arah menurunkan kontras. Ukuran lain naik dengan rasio sekitar 1,25.
abstract final class SkalaHuruf {
  static const minimal = 36.0;
  static const keterangan = 36.0;
  static const isi = 44.0;
  static const subjudul = 56.0;
  static const judul = 72.0;
  static const tampilan = 128.0;
  static const angkaBesar = 176.0;
}

/// Ukuran minimal target pilih (sentuh dan kursor gestur) di kanvas, sisi terpendek.
/// Pada 32 inci, 96 px sekitar 35 mm, cukup lebar untuk jitter kursor tangan.
const targetMinimal = 96.0;

abstract final class Jarak {
  static const xs = 8.0;
  static const s = 16.0;
  static const m = 24.0;
  static const l = 32.0;
  static const xl = 48.0;
  static const xxl = 64.0;
}

abstract final class Radius {
  static const blok = 8.0;
  static const kartu = 16.0;
}

const durasiGerak = Duration(milliseconds: 200);

// Arimo dibundel menurut spesifikasi; sampai berkas fontnya ditambahkan, pakai huruf
// sistem yang ukurannya sama (Arimo setara metrik dengan Liberation Sans dan Arial).
const _keluargaHuruf = 'Arimo';
const _cadanganHuruf = ['Liberation Sans', 'Arial', 'sans-serif'];

TextStyle _gaya(double ukuran, {FontWeight berat = FontWeight.w400, Color warna = Warna.teks}) => TextStyle(
      fontFamily: _keluargaHuruf,
      fontFamilyFallback: _cadanganHuruf,
      fontSize: ukuran,
      fontWeight: berat,
      color: warna,
      height: 1.18,
    );

ThemeData temaCermin() {
  final teks = TextTheme(
    displayLarge: _gaya(SkalaHuruf.tampilan, berat: FontWeight.w700),
    headlineLarge: _gaya(SkalaHuruf.judul, berat: FontWeight.w700),
    headlineMedium: _gaya(SkalaHuruf.subjudul),
    bodyLarge: _gaya(SkalaHuruf.isi),
    bodyMedium: _gaya(SkalaHuruf.keterangan, warna: Warna.teksRedup),
    labelLarge: _gaya(SkalaHuruf.isi, berat: FontWeight.w700),
  );
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Warna.latar,
    fontFamily: _keluargaHuruf,
    fontFamilyFallback: _cadanganHuruf,
    colorScheme: const ColorScheme.dark(
      surface: Warna.latar,
      primary: Warna.pengukuran,
      onPrimary: Warna.teks,
      secondary: Warna.teks,
    ),
    textTheme: teks,
    useMaterial3: true,
  );
}
