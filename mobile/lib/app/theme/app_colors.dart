import 'package:flutter/material.dart';

/// The colours that differ between the themes. The dark ones are the tokens of
/// the JamCon Figma file, which has no light version.
class AppPalette {
  const AppPalette._({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.accentSurface,
    required this.noteSurface,
    required this.text,
    required this.textMuted,
    required this.border,
    required this.emptyAvatar,
    required this.secondary,
    required this.success,
    required this.warning,
    required this.danger,
  });

  static const dark = AppPalette._(
    brightness: Brightness.dark,
    background: Color(0xFF111111),
    surface: Color(0xFF1C1C1C),
    accentSurface: Color(0xFF2B1650),
    noteSurface: Color(0xFF18121F),
    text: Colors.white,
    textMuted: Color(0xFFA3A3A3),
    border: Color(0xFF333333),
    emptyAvatar: Colors.white,
    secondary: Color(0xFFEC4899),
    success: Color(0xFF10B981),
    warning: Color(0xFFFCD34D),
    danger: Color(0xFFEF4444),
  );

  /// The signal colours are darker here, to be readable on white.
  static const light = AppPalette._(
    brightness: Brightness.light,
    background: Color(0xFFF8F7FC),
    surface: Colors.white,
    accentSurface: Color(0xFFE9DEFF),
    noteSurface: Color(0xFFFDFBFF),
    text: Color(0xFF171717),
    textMuted: Color(0xFF66616F),
    border: Color(0xFFDDD8E6),
    emptyAvatar: Color(0xFFDDD8E6),
    secondary: Color(0xFFDB2777),
    success: Color(0xFF047857),
    warning: Color(0xFFB45309),
    danger: Color(0xFFDC2626),
  );

  final Brightness brightness;
  final Color background;
  final Color surface;

  /// Behind what matters most on a page.
  final Color accentSurface;
  final Color noteSurface;
  final Color text;
  final Color textMuted;
  final Color border;
  final Color emptyAvatar;
  final Color secondary;
  final Color success;
  final Color warning;
  final Color danger;
}

/// Colour tokens of the theme that is on. See `ThemeScope` for switching.
abstract final class AppColors {
  static AppPalette palette = AppPalette.dark;

  static bool get isDark => palette.brightness == Brightness.dark;

  static Color get background => palette.background;
  static Color get surface => palette.surface;
  static Color get accentSurface => palette.accentSurface;
  static Color get noteSurface => palette.noteSurface;
  static Color get text => palette.text;
  static Color get textMuted => palette.textMuted;
  static Color get border => palette.border;
  static Color get emptyAvatar => palette.emptyAvatar;
  static Color get secondary => palette.secondary;
  static Color get success => palette.success;
  static Color get warning => palette.warning;
  static Color get danger => palette.danger;

  static const primary = Color(0xFF7C3AED);

  /// Main buttons, and other places that should stand out.
  static const primaryBright = Color(0xFF9F5BFF);
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryBright],
  );
  static const brandPink = Color(0xFFEC4899);
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, brandPink],
  );

  /// Selected cards and the secure badge.
  static const primaryTint = Color(0x217C3AED);

  /// The authorization code boxes.
  static const primaryTintSoft = Color(0x1A7C3AED);

  /// Over photos and maps, with white on top in both themes.
  static const overlayButton = Color(0x80000000);
  static const scrim = Color(0xB3000000);

  /// Material 3 colour used by the "Calender" button.
  static const m3PrimaryLight = Color(0xFF6750A4);
}
