import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

/// Single light theme built from the three token files.
abstract final class AppTheme {
  static const AppColorsExtension _colors = AppColorsExtension.light;

  static ColorScheme get colorScheme => const ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    error: AppColors.error,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    surfaceContainerLow: AppColors.surfaceContainerLow,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerHigh: AppColors.surfaceContainerHigh,
    surfaceContainerHighest: AppColors.surfaceContainerHighest,
    shadow: AppColors.shadow,
  );

  static ThemeData get light {
    final typography = AppTypographyExtension.standard();
    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      // The iOS branch of the adaptive layer reads the same palette through
      // the Cupertino theme; without this the Cupertino widgets fall back to
      // the framework defaults.
      cupertinoOverrideTheme: cupertino,
      textTheme: TextTheme(
        displayLarge: typography.display,
        headlineMedium: typography.headline,
        titleMedium: typography.title,
        bodyLarge: typography.body,
        bodyMedium: typography.bodySmall,
        labelSmall: typography.label,
        labelLarge: typography.action,
      ),
      extensions: <ThemeExtension<dynamic>>[
        _colors,
        AppSpacingExtension.standard,
        typography,
      ],
    );
  }

  static CupertinoThemeData get cupertino => const CupertinoThemeData(
    brightness: Brightness.light,
    primaryColor: AppColors.primary,
    primaryContrastingColor: AppColors.onPrimary,
    scaffoldBackgroundColor: AppColors.surface,
    barBackgroundColor: AppColors.surfaceContainer,
  );
}
