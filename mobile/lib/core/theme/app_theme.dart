import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Centralised Material 3 theme. Arabic-first typography is supplied with the
/// system font stack (Cairo/Tajawal when present on the device) so no extra font
/// download is required for the course demo.
abstract final class AppTheme {
  static ThemeData light(Brightness brightness) {
    final isLight = brightness == Brightness.light;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: isLight ? AppColors.primary : AppColors.primaryLight,
      secondary: AppColors.accent,
      surface: isLight ? AppColors.surface : const Color(0xFF14162B),
      error: AppColors.danger,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isLight ? AppColors.background : const Color(0xFF0D0F1E),
      fontFamily: 'Cairo',
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, isLight),
      appBarTheme: AppBarTheme(
        backgroundColor: isLight ? AppColors.background : const Color(0xFF0D0F1E),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: isLight ? AppColors.textPrimary : Colors.white,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          fontFamily: 'Cairo',
          color: isLight ? AppColors.textPrimary : Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: isLight ? AppColors.surface : const Color(0xFF181B32),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? AppColors.surface : const Color(0xFF181B32),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
        border: _border(AppColors.divider),
        enabledBorder: _border(isLight ? AppColors.divider : const Color(0xFF2A2E4D)),
        focusedBorder: _border(AppColors.primary, width: 1.6),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, width: 1.6),
        errorStyle: const TextStyle(color: AppColors.danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: 'Cairo',
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: 'Cairo',
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: 'Cairo',
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: isLight ? AppColors.surfaceMuted : const Color(0xFF232742),
        side: BorderSide.none,
        labelStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      dividerTheme: DividerThemeData(
        color: isLight ? AppColors.divider : const Color(0xFF2A2E4D),
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isLight ? AppColors.surface : const Color(0xFF181B32),
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  static OutlineInputBorder _border(Color color, {double width = 1.2}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static TextTheme _textTheme(TextTheme base, bool isLight) {
    final color = isLight ? AppColors.textPrimary : Colors.white;

    return base
        .apply(fontFamily: 'Cairo', bodyColor: color, displayColor: color)
        .copyWith(
          displaySmall: base.displaySmall?.copyWith(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w800,
            color: color,
          ),
          headlineMedium: base.headlineMedium?.copyWith(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w800,
            fontSize: 26,
            color: color,
          ),
          titleLarge: base.titleLarge?.copyWith(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: color,
          ),
          titleMedium: base.titleMedium?.copyWith(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: color,
          ),
          bodyLarge: base.bodyLarge?.copyWith(fontFamily: 'Cairo', fontSize: 15, color: color),
          bodyMedium: base.bodyMedium?.copyWith(
            fontFamily: 'Cairo',
            fontSize: 14,
            color: isLight ? AppColors.textSecondary : const Color(0xFFB9BDD4),
          ),
          labelLarge: base.labelLarge?.copyWith(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w700,
          ),
        );
  }
}