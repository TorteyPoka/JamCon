import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_radius.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  /// The theme for [AppColors.palette].
  static ThemeData current() {
    final base = AppColors.isDark
        ? const ColorScheme.dark()
        : const ColorScheme.light();
    return ThemeData(
      brightness: AppColors.palette.brightness,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // iPhones keep their own, which can be swiped back.
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: JamPageTransitionsBuilder(),
          TargetPlatform.windows: JamPageTransitionsBuilder(),
          TargetPlatform.linux: JamPageTransitionsBuilder(),
        },
      ),
      fontFamily: 'Geist',
      iconTheme: IconThemeData(color: AppColors.text),
      textTheme: TextTheme(
        headlineLarge: AppTypography.headlineLarge,
        headlineMedium: AppTypography.headlineMedium,
        headlineSmall: AppTypography.headlineSmall,
        bodyLarge: AppTypography.bodyLarge,
        bodyMedium: AppTypography.bodyMedium,
      ),
      colorScheme: base.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.background,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.text,
        error: AppColors.danger,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.primary,
        selectionColor: AppColors.primaryTint,
        selectionHandleColor: AppColors.primary,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface,
        contentTextStyle: AppTypography.geist(13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}
