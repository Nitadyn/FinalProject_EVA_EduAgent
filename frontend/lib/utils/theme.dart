import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ══════════════════════════════════════
  // EVA Color Palette
  // ══════════════════════════════════════
  static const Color primary = Color(0xFF14B8A6);       // Teal
  static const Color primaryDark = Color(0xFF0F766E);   // Deep Teal
  static const Color secondary = Color(0xFF60A5FA);     // Sky Blue
  static const Color accent = Color(0xFFF472B6);        // Pink EVA
  static const Color accent2 = Color(0xFF8B5CF6);       // Purple
  static const Color success = Color(0xFF22C55E);       // Emerald
  static const Color warning = Color(0xFFF59E0B);       // Orange
  static const Color background = Color(0xFFFFFFFF);    // White
  static const Color surface = Color(0xFFF8FAFC);       // Soft Gray
  static const Color border = Color(0xFFE5E7EB);        // Gray
  static const Color textDark = Color(0xFF1F2937);      // Dark
  static const Color subtitle = Color(0xFF6B7280);      // Gray
  static const Color subtitleLight = Color(0xFF94A3B8);  // Slate

  // Streak card
  static const Color streakBgStart = Color(0xFFFFE9B3);
  static const Color streakBgEnd = Color(0xFFFFD166);
  static const Color streakIcon = Color(0xFFF59E0B);

  // Quiz answer states
  static const Color quizCorrect = Color(0xFFDCFCE7);
  static const Color quizWrong = Color(0xFFFEE2E2);
  static const Color quizSelected = Color(0xFFCCFBF1);
  static const Color quizBorder = Color(0xFFCBD5E1);

  // EVA chat
  static const Color evaBubble = Color(0xFFF8FAFC);
  static const Color evaBadgeBg = Color(0xFFCCFBF1);
  static const Color evaBadgeText = Color(0xFF0F766E);

  // Stats
  static const Color statPointBg = Color(0xFFFEF3C7);
  static const Color statStreakBg = Color(0xFFFFF7ED);
  static const Color statStreakIcon = Color(0xFFF97316);

  static ThemeData get lightTheme {
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: background,
        onPrimary: Colors.white,
        onSurface: textDark,
      ),
      scaffoldBackgroundColor: background,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        titleTextStyle: GoogleFonts.outfit(
          color: textDark,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: const IconThemeData(color: textDark),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        hintStyle: const TextStyle(color: subtitle),
        labelStyle: const TextStyle(color: subtitle),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: subtitleLight,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: primaryDark),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    return baseTheme.copyWith(
      textTheme: GoogleFonts.outfitTextTheme(baseTheme.textTheme).apply(
        bodyColor: textDark,
        displayColor: textDark,
      ),
    );
  }
}
