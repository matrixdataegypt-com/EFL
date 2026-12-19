import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'efl_colors.dart';

class EflTheme {
  EflTheme._();

  static ThemeData light({bool isArabic = false}) {
    final baseText = isArabic
        ? GoogleFonts.cairoTextTheme()
        : GoogleFonts.interTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: EflColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: EflColors.navy,
        secondary: EflColors.red,
        tertiary: EflColors.gold,
        surface: EflColors.lightSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: EflColors.lightText,
        outline: EflColors.lightBorder,
      ),
      textTheme: baseText.apply(
        bodyColor: EflColors.lightText,
        displayColor: EflColors.lightText,
      ),
      cardTheme: CardThemeData(
        color: EflColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: EflColors.lightBorder),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: EflColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EflColors.lightSurfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EflColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EflColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EflColors.navy, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EflColors.red,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: EflColors.lightSurface,
        selectedItemColor: EflColors.red,
        unselectedItemColor: EflColors.lightMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      ),
    );
  }

  static ThemeData dark({bool isArabic = false}) {
    final baseText = isArabic
        ? GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.interTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: EflColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: EflColors.gold,
        secondary: EflColors.red,
        tertiary: EflColors.gold,
        surface: EflColors.darkSurface,
        onPrimary: EflColors.navyDark,
        onSecondary: Colors.white,
        onSurface: EflColors.darkText,
        outline: EflColors.darkBorder,
      ),
      textTheme: baseText.apply(
        bodyColor: EflColors.darkText,
        displayColor: EflColors.darkText,
      ),
      cardTheme: CardThemeData(
        color: EflColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: EflColors.darkBorder),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: EflColors.navyDark,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EflColors.darkSurfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EflColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EflColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EflColors.gold, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EflColors.red,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: EflColors.navyDark,
        selectedItemColor: EflColors.gold,
        unselectedItemColor: EflColors.darkMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      ),
    );
  }
}
