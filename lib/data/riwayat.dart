// Riwayat check-in untuk layar Tren 30 hari. Hanya angka agregat dan label: tidak ada citra,
// audio, atau sinyal mentah (ADR-14). Bawaan di memori; berkas JSON lokal hanya bila jalurnya
// diberikan lewat --dart-define=MOODIN_RIWAYAT=<jalur> (di luar repo).

import 'dart:convert';
import 'dart:io';

/// Aturan check-in data primer (keputusan bimbingan 8 Des 2026; config/protokol_lab.yaml
/// di Software-Architecture). Teks di layar Pengaturan memakai nilai ini.
abstract final class AturanCheckin {
  static const durasiHari = 30;
  static const minimalValid = 15;
  static const hariPanas = [1, 8, 15, 22, 30];
  static const faseUkurS = 120;
}

class CatatanCheckin {
  CatatanCheckin({
    required this.waktu,
    required this.dataCukup,
    required this.simulasi,
    this.moodLabel,
    this.moodId,
    this.stressLabel,
    this.samValence,
    this.samArousal,
  });

  factory CatatanCheckin.dariJson(Map<String, Object?> d) => CatatanCheckin(
        waktu: DateTime.parse(d['waktu']! as String),
        dataCukup: d['data_cukup'] == true,
        simulasi: d['simulasi'] == true,
        moodLabel: d['mood_label'] as String?,
        moodId: d['mood_id'] as int?,
        stressLabel: d['stress_label'] as String?,
        samValence: d['sam_valence'] as int?,
        samArousal: d['sam_arousal'] as int?,
      );

  final DateTime waktu;
  final bool dataCukup;
  final bool simulasi;
  final String? moodLabel;
  final int? moodId;
  final String? stressLabel;

  /// Rating SAM 1..9 dari pengguna (laporan diri); null bila dilewati.
  int? samValence;
  int? samArousal;

  /// Check-in valid: gerbang mutu lulus, bukan simulasi, dan SAM terisi.
  bool get valid => dataCukup && !simulasi && samValence != null && samArousal != null;

  Map<String, Object?> keJson() => {
        'waktu': waktu.toIso8601String(),
        'data_cukup': dataCukup,
        'simulasi': simulasi,
        'mood_label': moodLabel,
        'mood_id': moodId,
        'stress_label': stressLabel,
        'sam_valence': samValence,
        'sam_arousal': samArousal,
      };
}

class Riwayat {
  Riwayat({this.berkas});

  /// Berkas JSON lokal; null = hanya di memori (hilang saat aplikasi ditutup).
  final String? berkas;
  final List<CatatanCheckin> catatan = [];

  static const _batas = 400;

  void muat() {
    final b = berkas;
    if (b == null || !File(b).existsSync()) return;
    try {
      final d = jsonDecode(File(b).readAsStringSync()) as List<Object?>;
      catatan
        ..clear()
        ..addAll(d.map((e) => CatatanCheckin.dariJson(e! as Map<String, Object?>)));
    } on FormatException {
      // Berkas rusak tidak menghentikan aplikasi; riwayat mulai kosong.
      catatan.clear();
    }
  }

  void simpan() {
    final b = berkas;
    if (b == null) return;
    File(b).writeAsStringSync(jsonEncode([for (final c in catatan) c.keJson()]));
  }

  void tambah(CatatanCheckin c) {
    catatan.add(c);
    if (catatan.length > _batas) catatan.removeRange(0, catatan.length - _batas);
    simpan();
  }

  /// Catatan dalam [hari] hari terakhir sampai [sekarang], terbaru di akhir.
  List<CatatanCheckin> dalamHari(DateTime sekarang, {int hari = AturanCheckin.durasiHari}) {
    final awal = DateTime(sekarang.year, sekarang.month, sekarang.day).subtract(Duration(days: hari - 1));
    return [for (final c in catatan) if (!c.waktu.isBefore(awal) && !c.waktu.isAfter(sekarang)) c];
  }

  int jumlahValid(DateTime sekarang) => dalamHari(sekarang).where((c) => c.valid).length;
}
