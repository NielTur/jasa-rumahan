import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  // Font lokal/sistem aman saat offline (bebas HTTP fetch ke fonts.gstatic.com).
  static const String _sansFontFamily = 'Plus Jakarta Sans';
  static const List<String> _sansFontFallback = [
    'Segoe UI',
    'Roboto',
    'Helvetica Neue',
    'Arial',
    'sans-serif',
  ];

  static const String _monoFontFamily = 'JetBrains Mono';
  static const List<String> _monoFontFallback = [
    'Cascadia Mono',
    'Consolas',
    'Roboto Mono',
    'monospace',
  ];

  static TextStyle _sans({
    double? fontSize,
    FontWeight? fontWeight,
    double? height,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: _sansFontFamily,
      fontFamilyFallback: _sansFontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      color: color,
    );
  }

  static TextStyle mono({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.charcoalSlate,
    double? height,
  }) {
    return TextStyle(
      fontFamily: _monoFontFamily,
      fontFamilyFallback: _monoFontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData get lightTheme {
    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.forestDeep,
        primary: AppColors.forestDeep,
        secondary: AppColors.emeraldActive,
        tertiary: AppColors.sageFresh,
        surface: Colors.white,
        error: AppColors.coralDanger,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.canvasCream,
      fontFamily: _sansFontFamily,
      fontFamilyFallback: _sansFontFallback,
    );

    final textTheme = baseTheme.textTheme
        .apply(
          fontFamily: _sansFontFamily,
          fontFamilyFallback: _sansFontFallback,
          bodyColor: AppColors.charcoalSlate,
          displayColor: AppColors.charcoalSlate,
        )
        .copyWith(
          headlineMedium: _sans(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.25,
            color: AppColors.charcoalSlate,
          ),
          titleLarge: _sans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 1.3,
            color: AppColors.charcoalSlate,
          ),
          titleMedium: _sans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.35,
            color: AppColors.charcoalSlate,
          ),
          labelLarge: _sans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.3,
            color: AppColors.charcoalSlate,
          ),
          bodyMedium: _sans(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            height: 1.5,
            color: AppColors.charcoalSlate,
          ),
          bodySmall: _sans(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: AppColors.mutedStone,
          ),
        );

    return baseTheme.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvasCream,
        foregroundColor: AppColors.charcoalSlate,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _sans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.charcoalSlate,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderHairline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderHairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderHairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.emeraldActive,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.coralDanger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.coralDanger,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forestDeep,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge?.copyWith(color: Colors.white),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.mintTint,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
