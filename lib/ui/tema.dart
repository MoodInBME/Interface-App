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
  // Teks di atas kartu berwarna pastel.
  static const teksDiKartu = Color(0xFF1F2937);

  static const akuisisi = Color(0xFF2978D5);
  static const pengukuran = Color(0xFF19836D);
  static const luaran = Color(0xFFB75A1D);

  static const sinyalBaik = Color(0xFF19836D);
  static const sinyalSedang = Color(0xFFC98A00);
  static const sinyalBuruk = Color(0xFFC0392B);
  static const terputus = Color(0xFF6B7C93);
  static const simulasiLatar = Color(0xFFE0A100);
  static const simulasiTeks = Color(0xFF000000);

  /// Isi kartu per mood_id kontrak (0 Ceria, 1 Cemas, 2 Tertekan, 3 Rileks, 4 Netral),
  /// sama dengan kuadran Gambar 3.1 naskah.
  static const mood = <int, Color>{
    0: Color(0xFFD4EFD9),
    1: Color(0xFFF8D3D8),
    2: Color(0xFFD3E4F7),
    3: Color(0xFFFBE0C8),
    4: Color(0xFFFFF2B3),
  };
}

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
    displayLarge: _gaya(96, berat: FontWeight.w700),
    headlineLarge: _gaya(64, berat: FontWeight.w700),
    headlineMedium: _gaya(48),
    bodyLarge: _gaya(36),
    bodyMedium: _gaya(28, warna: Warna.teksRedup),
    labelLarge: _gaya(36, berat: FontWeight.w700),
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
