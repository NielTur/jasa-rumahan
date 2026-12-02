import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  // Font utama dan fallback offline-safe (tidak melakukan HTTP fetch ke fonts.gstatic.com).
  static const String _sansFontFamily = 'Plus Jakarta Sans';
  static const List<String> _sansFontFallback = [
    'Segoe UI',
    'Roboto',
    'sans-serif',
  ];
  static const String _monoFontFamily = 'JetBrains Mono';
  static const List<String> _monoFontFallback = [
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

  /// Gaya angka & kode pesanan sejajar vertikal (Tabular Figures / JetBrains Mono).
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
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.forestDeep,
      onPrimary: Colors.white,
      secondary: AppColors.emeraldActive,
      onSecondary: Colors.white,
      tertiary: AppColors.sageFresh,
      onTertiary: Colors.white,
      error: AppColors.coralDanger,
      onError: Colors.white,
      surface: Colors.white,
      onSurface: AppColors.charcoalSlate,
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvasCream,
      fontFamily: _sansFontFamily,
      fontFamilyFallback: _sansFontFallback,
    );

    // Skala hirarki teks mobile sesuai spesifikasi AI Studio:
    // Hero Headline 22sp Bold 700, Section Title 16sp SemiBold 600,
    // Card Title/Button 14sp SemiBold 600, Body Regular 13sp Regular 400,
    // Metadata/Caption 11sp Medium 500.
    final textTheme = baseTheme.textTheme
        .apply(
          fontFamily: _sansFontFamily,
          fontFamilyFallback: _sansFontFallback,
        )
        .copyWith(
          headlineMedium: _sans(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.25,
            color: AppColors.charcoalSlate,
          ),
          headlineSmall: _sans(
            fontSize: 20,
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
      dividerColor: AppColors.borderHairline,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvasCream,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.charcoalSlate,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _sans(
          color: AppColors.charcoalSlate,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderHairline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forestDeep,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: textTheme.labelLarge?.copyWith(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forestDeep,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          textStyle: textTheme.labelLarge?.copyWith(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forestDeep,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: AppColors.borderHairline),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceSand.withValues(alpha: 0.55),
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
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceSand,
        selectedColor: AppColors.mintTint,
        side: const BorderSide(color: AppColors.borderHairline),
        labelStyle: textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.charcoalSlate,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.mintTint,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return _sans(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.forestDeep : AppColors.mutedStone,
          );
        }),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
