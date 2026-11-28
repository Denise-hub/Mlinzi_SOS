import 'package:flutter/material.dart';

class AppColors {
  static const midnight = Color(0xFF101828);
  static const steel = Color(0xFF1D2939);
  static const alert = Color(0xFFE53935);
  static const softWhite = Color(0xFFF9FAFB);
  static const mutedBlue = Color(0xFF8DA9D4);
  static const panel = Color(0xFF243347);
}

class AppSpace {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const radius = 16.0;
  static const radiusLg = 22.0;
  static const icon = 22.0;
  static const tap = 48.0;
}

class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.alert,
      onPrimary: AppColors.softWhite,
      secondary: AppColors.mutedBlue,
      surface: AppColors.steel,
      onSurface: AppColors.softWhite,
      error: AppColors.alert,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.midnight,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: AppColors.softWhite,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.softWhite,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.softWhite,
        ),
        bodyMedium: TextStyle(
          fontSize: 15,
          height: 1.45,
          color: AppColors.softWhite,
        ),
        bodySmall: TextStyle(
          fontSize: 13,
          height: 1.4,
          color: AppColors.mutedBlue,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedBlue,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.midnight,
        foregroundColor: AppColors.softWhite,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.steel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.radiusLg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.midnight,
        indicatorColor: AppColors.alert.withValues(alpha: 0.14),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: AppSpace.icon,
            color: selected ? AppColors.alert : AppColors.mutedBlue,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.alert : AppColors.mutedBlue,
          );
        }),
      ),
    );
  }
}
