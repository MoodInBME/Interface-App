// Tema cermin. Latar hitam bukan pilihan gaya: di balik cermin dua arah, piksel hitam
// tidak memancarkan cahaya sehingga bagian itu tetap terlihat sebagai cermin. Teks dibuat
// besar karena dibaca dari jarak sekitar satu meter.

import 'package:flutter/material.dart';

abstract final class Warna {
  static const latar = Color(0xFF000000);
  static const teks = Color(0xFFF2F2F2);
  static const teksRedup = Color(0xFF9AA3AD);
  static const garis = Color(0xFF3A3F45);
  // Satu aksen dari warna merek MoodIn, hanya untuk aksi utama dan kursor.
  static const aksen = Color(0xFFFF9898);
  static const peringatan = Color(0xFFFFC46B);
  static const baik = Color(0xFF8FD6A8);
}

ThemeData temaCermin() {
  const teks = TextTheme(
    displayMedium: TextStyle(fontSize: 64, fontWeight: FontWeight.w300, color: Warna.teks),
    headlineMedium: TextStyle(fontSize: 34, fontWeight: FontWeight.w400, color: Warna.teks),
    titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: Warna.teks),
    bodyLarge: TextStyle(fontSize: 22, color: Warna.teks, height: 1.35),
    bodyMedium: TextStyle(fontSize: 18, color: Warna.teksRedup, height: 1.35),
    labelLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
  );
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Warna.latar,
    colorScheme: const ColorScheme.dark(
      surface: Warna.latar,
      primary: Warna.aksen,
      onPrimary: Color(0xFF1A0E0E),
      secondary: Warna.teks,
    ),
    textTheme: teks,
    useMaterial3: true,
  );
}
