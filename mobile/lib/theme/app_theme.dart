import 'package:flutter/material.dart';

class AppTheme {
  // Refined Zinc-Charcoal Palette (No pure #000000)
  static const Color background = Color(0xFF0C0C0E);
  static const Color surface = Color(0xFF16161A);
  static const Color surfaceElevated = Color(0xFF1F1F25);
  static const Color borderHairline = Color(0x14FFFFFF); // white 8%
  static const Color borderHighlight = Color(0x1FFFFFFF); // white 12%

  // Single Desaturated Warm Accent -> Fresh Green + Multi-color Accents
  static const Color primary = Color(0xFF22C55E);
  static const Color accentCoral = Color(0xFFFF6B4A);  // Chia sẻ / Nổi bật
  static const Color accentSky = Color(0xFF38BDF8);    // Bản đồ / Địa điểm
  static const Color accentViolet = Color(0xFFA855F7); // Đã lưu / AI
  static const Color accentAmber = Color(0xFFF59E0B);  // Bookmark / Nhắc nhở
  static const Color textPrimary = Color(0xFFF4F4F5);
  static const Color textSecondary = Color(0xFF8E8E98);

  // 3 Mức Đánh Giá Món Ăn Chuẩn (Calibrated saturation)
  static const Color ratingGood = Color(0xFF22C55E); // Ngon
  static const Color ratingOk = Color(0xFFF59E0B);   // Ổn
  static const Color ratingBad = Color(0xFFEF4444);  // Né

  // Fluid Spring Curve (cubic-bezier(0.32, 0.72, 0, 1))
  static const Curve fluidCurve = Cubic(0.32, 0.72, 0, 1);

  static Color ratingColor(String rating) {
    switch (rating.toUpperCase()) {
      case 'GOOD':
        return ratingGood;
      case 'OK':
        return ratingOk;
      case 'BAD':
        return ratingBad;
      case 'SAVED':
        return accentViolet;
      default:
        return textSecondary;
    }
  }

  static String ratingLabel(String rating) {
    switch (rating.toUpperCase()) {
      case 'GOOD':
        return 'Ngon';
      case 'OK':
        return 'Ổn';
      case 'BAD':
        return 'Né';
      default:
        return rating;
    }
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        surface: surface,
        onPrimary: Color(0xFF111113),
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderHairline, width: 1),
        ),
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        hintStyle: const TextStyle(color: textSecondary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderHairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderHairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ratingBad, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: const Color(0xFF111113),
          elevation: 0,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: -0.2,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          minimumSize: const Size.fromHeight(50),
        ),
      ),
    );
  }
}
