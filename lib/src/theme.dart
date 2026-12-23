import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF061E27);
  static const deepNavy = Color(0xFF03141B);
  static const gold = Color(0xFFE7B64D);
  static const cream = Color(0xFFF7F1E6);
  static const ink = Color(0xFF11242B);
  static const muted = Color(0xFF66777D);
  static const success = Color(0xFF1D8A68);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.gold,
    brightness: Brightness.light,
    primary: AppColors.navy,
    secondary: AppColors.gold,
    surface: AppColors.cream,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    fontFamily: 'serif',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 7,
      shadowColor: Colors.black.withValues(alpha: .18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
