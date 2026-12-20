import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'efl_colors.dart';

/// Broadcast-inspired visual system shared by every EFL screen.
class EflTheme {
  EflTheme._();

  static ThemeData light({bool isArabic = false}) {
    final baseText = isArabic ? GoogleFonts.cairoTextTheme() : GoogleFonts.interTextTheme();
    return _build(
      brightness: Brightness.light,
      baseText: baseText,
      background: EflColors.lightBg,
      surface: EflColors.lightSurface,
      surfaceAlt: const Color(0xFFEBEFF4),
      text: EflColors.lightText,
      muted: EflColors.lightMuted,
      border: const Color(0xFFD8E0E9),
      primary: EflColors.navy,
      onPrimary: Colors.white,
      focus: EflColors.red,
      appBar: EflColors.navy,
    );
  }

  static ThemeData dark({bool isArabic = false}) {
    final baseText = isArabic
        ? GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    return _build(
      brightness: Brightness.dark,
      baseText: baseText,
      background: EflColors.darkBg,
      surface: EflColors.darkSurface,
      surfaceAlt: EflColors.darkSurfaceAlt,
      text: EflColors.darkText,
      muted: EflColors.darkMuted,
      border: EflColors.darkBorder,
      primary: EflColors.gold,
      onPrimary: EflColors.navyDark,
      focus: EflColors.gold,
      appBar: EflColors.navyDark,
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required TextTheme baseText,
    required Color background,
    required Color surface,
    required Color surfaceAlt,
    required Color text,
    required Color muted,
    required Color border,
    required Color primary,
    required Color onPrimary,
    required Color focus,
    required Color appBar,
  }) {
    final dark = brightness == Brightness.dark;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: border, width: 0.8),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: onPrimary,
        secondary: EflColors.red,
        onSecondary: Colors.white,
        tertiary: EflColors.gold,
        onTertiary: EflColors.navyDark,
        error: EflColors.red,
        onError: Colors.white,
        surface: surface,
        onSurface: text,
        outline: border,
        outlineVariant: border.withValues(alpha: 0.65),
        surfaceContainerHighest: surfaceAlt,
      ),
      textTheme: baseText.apply(bodyColor: text, displayColor: text).copyWith(
        headlineLarge: baseText.headlineLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.8),
        headlineMedium: baseText.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5),
        titleLarge: baseText.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        titleMedium: baseText.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        labelLarge: baseText.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: appBar,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape,
        clipBehavior: Clip.antiAlias,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 0.8, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: TextStyle(color: muted, fontSize: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: focus, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: EflColors.red)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EflColors.red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: muted.withValues(alpha: 0.2),
          disabledForegroundColor: muted,
          elevation: 0,
          minimumSize: const Size.fromHeight(50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: border),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceAlt,
        selectedColor: dark ? EflColors.gold.withValues(alpha: 0.18) : EflColors.redSoft,
        labelStyle: TextStyle(color: text, fontWeight: FontWeight.w700, fontSize: 12),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: dark ? EflColors.navyDark : surface,
        selectedItemColor: dark ? EflColors.gold : EflColors.red,
        unselectedItemColor: muted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: dark ? EflColors.gold : EflColors.red),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? EflColors.darkSurfaceAlt : EflColors.navy,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
