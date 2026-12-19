import 'package:flutter/material.dart';

/// EFL – Egyptian Fantasy League Official Brand Palette
class EflColors {
  EflColors._();

  // Brand Core
  static const Color navy = Color(0xFF172B45);
  static const Color navyDark = Color(0xFF0F1E32);
  static const Color navyCard = Color(0xFF1D3554);
  static const Color red = Color(0xFFC62828);
  static const Color redSoft = Color(0xFFFDECEC);
  static const Color gold = Color(0xFFD6A63C);
  static const Color goldSoft = Color(0xFFFBF5E6);

  // Semantic
  static const Color green = Color(0xFF007B4F);
  static const Color greenBright = Color(0xFF00875A);
  static const Color greenSoft = Color(0xFFE6F5EE);
  static const Color pitchGreen = Color(0xFF0E8A55);
  static const Color pitchGreenDark = Color(0xFF0B7246);
  static const Color pitchLine = Color(0x66FFFFFF);

  // Light Surfaces
  static const Color lightBg = Color(0xFFF4F5F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFECEFF3);
  static const Color lightBorder = Color(0xFFDDE2E8);
  static const Color lightText = Color(0xFF202A36);
  static const Color lightMuted = Color(0xFF64748B);

  // Dark Surfaces
  static const Color darkBg = Color(0xFF0B1523);
  static const Color darkSurface = Color(0xFF13233A);
  static const Color darkSurfaceAlt = Color(0xFF1B304D);
  static const Color darkBorder = Color(0xFF253C5C);
  static const Color darkText = Color(0xFFF1F5F9);
  static const Color darkMuted = Color(0xFF94A3B8);

  // Fixture Difficulty Rating (FDR 1..5)
  static Color fdrColor(int rating) {
    switch (rating) {
      case 1:
      case 2:
        return green;
      case 3:
        return gold;
      case 4:
      case 5:
        return red;
      default:
        return lightMuted;
    }
  }

  static Color fdrBg(int rating) {
    switch (rating) {
      case 1:
      case 2:
        return greenSoft;
      case 3:
        return goldSoft;
      case 4:
      case 5:
        return redSoft;
      default:
        return lightSurfaceAlt;
    }
  }
}
