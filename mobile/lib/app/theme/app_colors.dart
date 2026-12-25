import 'package:flutter/material.dart';

/// Colour tokens, taken from the JamCon Figma file.
abstract final class AppColors {
  static const primary = Color(0xFF7C3AED);
  static const secondary = Color(0xFFEC4899);

  /// Main buttons, and other places that should stand out.
  static const primaryBright = Color(0xFF9F5BFF);
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryBright],
  );
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  static const backgroundLight = Color(0xFFF8F7FC);
  static const backgroundDark = Color(0xFF111111);

  static const surfaceLight = Colors.white;
  static const surfaceDark = Color(0xFF1C1C1C);

  static const textPrimaryLight = Color(0xFF171717);
  static const textPrimaryDark = Colors.white;

  static const textSecondaryLight = Color(0xFF737373);
  static const textSecondaryDark = Color(0xFFA3A3A3);

  static const border = Color(0xFF333333);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFFCD34D);
  static const danger = Color(0xFFEF4444);

  /// Selected cards and the secure badge.
  static const primaryTint = Color(0x217C3AED);

  /// The authorization code boxes.
  static const primaryTintSoft = Color(0x1A7C3AED);

  static const overlayButton = Color(0x80000000);
  static const scrim = Color(0xB3000000);

  /// Material 3 colours used by the "Clear" and "Calender" buttons.
  static const m3OnPrimaryDark = Color(0xFF381E72);
  static const m3PrimaryLight = Color(0xFF6750A4);
}
