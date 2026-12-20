import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'efl_colors.dart';

class EflTheme {
  EflTheme._();

  static ThemeData light({bool isArabic = false}) {
    final base = isArabic ? GoogleFonts.cairoTextTheme() : GoogleFonts.interTextTheme();
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: EflColors.lightBorder),
    );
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
      textTheme: base.apply(bodyColor: EflColors.lightText, displayColor: EflColors.lightText).copyWith(
        headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5),
        titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w900),
        titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      cardTheme: CardThemeData(color: EflColors.lightSurface, elevation: 0, margin: EdgeInsets.zero, shape: shape),
      appBarTheme: const AppBarTheme(
        backgroundColor: EflColors.navy, foregroundColor: Colors.white,
        elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
      ),
      dividerTheme: const DividerThemeData(color: EflColors.lightBorder, thickness: 1, space: 1),
      chipTheme: ChipThemeData(
        backgroundColor: EflColors.lightSurfaceAlt,
        selectedColor: EflColors.navy,
        side: const BorderSide(color: EflColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: EflColors.lightSurfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: EflColors.lightBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: EflColors.lightBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: EflColors.navy, width: 1.6)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
        backgroundColor: EflColors.red, foregroundColor: Colors.white, elevation: 0,
        minimumSize: const Size.fromHeight(50), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: EflColors.navy, side: const BorderSide(color: EflColors.lightBorder),
        minimumSize: const Size.fromHeight(46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      )),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: EflColors.lightSurface, selectedItemColor: EflColors.red,
        unselectedItemColor: EflColors.lightMuted, type: BottomNavigationBarType.fixed,
        elevation: 0, selectedLabelStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900),
        unselectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: EflColors.lightSurface, selectedIconTheme: IconThemeData(color: EflColors.red),
        unselectedIconTheme: IconThemeData(color: EflColors.lightMuted),
        selectedLabelTextStyle: TextStyle(color: EflColors.red, fontWeight: FontWeight.w800),
      ),
    );
  }

  static ThemeData dark({bool isArabic = false}) {
    final base = isArabic ? GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme) : GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: EflColors.darkBorder),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: EflColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: EflColors.gold, secondary: EflColors.red, tertiary: EflColors.gold,
        surface: EflColors.darkSurface, onPrimary: EflColors.navyDark,
        onSecondary: Colors.white, onSurface: EflColors.darkText, outline: EflColors.darkBorder,
      ),
      textTheme: base.apply(bodyColor: EflColors.darkText, displayColor: EflColors.darkText).copyWith(
        headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5),
        titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w900),
        titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      cardTheme: CardThemeData(color: EflColors.darkSurface, elevation: 0, margin: EdgeInsets.zero, shape: shape),
      appBarTheme: const AppBarTheme(
        backgroundColor: EflColors.navyDark, foregroundColor: Colors.white,
        elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
      ),
      dividerTheme: const DividerThemeData(color: EflColors.darkBorder, thickness: 1, space: 1),
      chipTheme: ChipThemeData(
        backgroundColor: EflColors.darkSurfaceAlt, selectedColor: EflColors.gold,
        side: const BorderSide(color: EflColors.darkBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: EflColors.darkSurfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: EflColors.darkBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: EflColors.darkBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: EflColors.gold, width: 1.6)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
        backgroundColor: EflColors.red, foregroundColor: Colors.white, elevation: 0,
        minimumSize: const Size.fromHeight(50), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: EflColors.darkText, side: const BorderSide(color: EflColors.darkBorder),
        minimumSize: const Size.fromHeight(46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      )),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: EflColors.navyDark, selectedItemColor: EflColors.gold,
        unselectedItemColor: EflColors.darkMuted, type: BottomNavigationBarType.fixed,
        elevation: 0, selectedLabelStyle: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900),
        unselectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: EflColors.darkSurface, selectedIconTheme: IconThemeData(color: EflColors.gold),
        unselectedIconTheme: IconThemeData(color: EflColors.darkMuted),
        selectedLabelTextStyle: TextStyle(color: EflColors.gold, fontWeight: FontWeight.w800),
      ),
    );
  }
}
