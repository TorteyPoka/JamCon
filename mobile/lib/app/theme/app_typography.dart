import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Sora is the display face, Geist the text face and Inter the face of the
/// authorization codes. Line heights are Figma's "auto", which Figma rounds to
/// whole pixels.
abstract final class AppTypography {
  static const _fallback = ['Taka', 'Inter'];

  static TextStyle _style(
    String family,
    double lineRatio,
    double size,
    FontWeight weight,
    Color color,
    double? height,
  ) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: _fallback,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    color: color,
    height: height ?? (size * lineRatio).round() / size,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static TextStyle sora(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.textPrimaryDark,
    double? height,
  }) => _style('Sora', 1.26, size, weight, color, height);

  static TextStyle geist(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.textPrimaryDark,
    double? height,
  }) => _style('Geist', 1.3, size, weight, color, height);

  static TextStyle inter(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = AppColors.textPrimaryDark,
  }) => _style('Inter', 1.21, size, weight, color, null);

  /// Material 3 "label large".
  static const materialLabel = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    letterSpacing: 0.1,
    color: Colors.white,
  );

  static final headlineLarge = sora(32, weight: FontWeight.w800);
  static final headlineMedium = sora(24);
  static final headlineSmall = sora(20);
  static final bodyLarge = geist(16);
  static final bodyMedium = geist(14);
}
