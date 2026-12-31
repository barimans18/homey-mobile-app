import 'package:flutter/material.dart';

/// Palet warna resmi Homey berdasarkan docs/design_system.md (WCAG AA compliant)
class AppColors {
  AppColors._();

  /// Background: #FDFBF7 (Warm off-white)
  static const Color background = Color(0xFFFDFBF7);

  /// Text Primary: #3D405B (Soft Navy/Grey, hindari hitam pekat)
  static const Color textPrimary = Color(0xFF3D405B);

  /// Text Muted: #5C6279 (Soft Navy Slate untuk subtitle & label, kontras >= 4.5:1)
  static const Color textMuted = Color(0xFF5C6279);

  /// Accent Green (Budget/Success/Tunai): #81B29A (Sage green)
  static const Color accentGreen = Color(0xFF81B29A);

  /// Accent Terracotta (Primary Action/Buttons besar >= 16px w700): #E07A5F
  static const Color accentTerracotta = Color(0xFFE07A5F);

  /// Terracotta kontras tinggi untuk chip/teks putih berukuran kecil (>= 4.5:1)
  static const Color terracottaDeep = Color(0xFFC45B3F);

  /// Accent Yellow (Warning/Kids/Meals/Gold Savings): #F2CC8F
  static const Color accentYellow = Color(0xFFF2CC8F);

  /// Soft surface container
  static const Color surface = Colors.white;

  /// Card border outline
  static const Color border = Color(0xFFEFECE6);

  /// Track latar netral hangat untuk segmented control
  static const Color segmentedTrack = Color(0xFFF4F1EA);

  /// Error / Deficit border & accent
  static const Color error = Color(0xFFE05353);

  /// Semantic: Tunai (Cash) - Keluarga Sage Green
  static const Color cashSurface = Color(0xFFEAF4EF);
  static const Color cashText = Color(0xFF275947);

  /// Semantic: Cashless - Keluarga Soft Navy
  static const Color cashlessSurface = Color(0xFFEEF0F6);
  static const Color cashlessText = Color(0xFF3D405B);

  /// Semantic: Kebutuhan Anak (Gamila), Langganan & Tabungan Emas
  static const Color kidsSurface = Color(0xFFFDF6E7);
  static const Color kidsText = Color(0xFF6B4B16);

  /// Semantic: Defisit / Warning Card (kontras ~7:1)
  static const Color deficitSurface = Color(0xFFFDECEC);
  static const Color deficitText = Color(0xFF9B1C1C);
}
