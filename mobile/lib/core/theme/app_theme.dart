import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF0B0B1A);
  static const surface = Color(0xFF14142B);
  static const purple = Color(0xFF7C4DFF);
  static const cyan = Color(0xFF00E5FF);
  static const gradient = LinearGradient(colors: [purple, cyan]);
}

class AppTheme {
  static ThemeData get dark => ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.purple,
          secondary: AppColors.cyan,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white10,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      );
}
