import 'package:flutter/material.dart';
import 'package:renda_na_rota/core/extension/drive_metric_colors.dart';
import 'package:renda_na_rota/core/theme/app_colors.dart';
import 'package:renda_na_rota/core/theme/app_typography.dart';

class AppTheme {
  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      surface: AppColors.surface,
      onSurface: AppColors.onSurface,
      surfaceContainerLowest: AppColors.surfaceContainerLowest,
      surfaceContainerLow: AppColors.surfaceContainerLow,
      surfaceContainer: AppColors.surfaceContainer,
      surfaceContainerHigh: AppColors.surfaceContainerHigh,
      surfaceContainerHighest: AppColors.surfaceContainerHighest,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      textTheme: AppTypography.textTheme(AppColors.onSurface),
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 80,
        backgroundColor: AppColors.surfaceContainer,
        indicatorColor: AppColors.secondaryContainer,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      extensions: const <ThemeExtension<dynamic>>[
        DriverMetricsColors(
          income: AppColors.incomeGreen,
          expense: AppColors.expenseRed,
          fuel: AppColors.fuelOrange,
          maintenance: AppColors.maintenancePurple,
          cardBackground: AppColors.surfaceContainer,
        ),
      ],
    );
  }

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF81D7B0),
      onPrimary: Color(0xFF003825),
      primaryContainer: Color(0xFF005138),
      onPrimaryContainer: Color(0xFF9DF4CB),
      secondary: Color(0xFFB3CCBF),
      onSecondary: Color(0xFF1E352B),
      secondaryContainer: Color(0xFF354B41),
      onSecondaryContainer: Color(0xFFCFE8DA),
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      errorContainer: Color(0xFF93000A),
      onErrorContainer: Color(0xFFFFDAD6),
      surface: Color(0xFF111412),
      onSurface: Color(0xFFE1E3DF),
      surfaceContainerLowest: Color(0xFF0C0F0D),
      surfaceContainerLow: Color(0xFF191C1A),
      surfaceContainer: Color(0xFF1D201E),
      surfaceContainerHigh: Color(0xFF282B28),
      surfaceContainerHighest: Color(0xFF333633),
      outline: Color(0xFF89938C),
      outlineVariant: Color(0xFF3F4943),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF111412),
      textTheme: AppTypography.textTheme(const Color(0xFFE1E3DF)),
      cardTheme: CardThemeData(
        color: const Color(0xFF1D201E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      extensions: const <ThemeExtension<dynamic>>[
        DriverMetricsColors(
          income: Color(0xFF81D7B0),
          expense: Color(0xFFFFB4AB),
          fuel: Color(0xFFFFB74D),
          maintenance: Color(0xFFD0BCFF),
          cardBackground: Color(0xFF1D201E),
        ),
      ],
    );
  }
}