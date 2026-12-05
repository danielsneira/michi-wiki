import 'package:material_ui/material_ui.dart';

/// The only color literals in the repo (design system section 2).
abstract final class AppColors {
  static const Color primary = Color(0xFF1A1A1A);
  static const Color primaryPressed = Color(0xFF000000);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF111111);
  static const Color onSurfaceVariant = Color(0xFF5C5C5C);
  static const Color onDisabled = Color(0xFF9E9E9A);
  static const Color outline = Color(0xFF8A8A85);
  static const Color outlineVariant = Color(0x1F1A1A1A);
  static const Color error = Color(0xFFB3261E);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF7F7F5);
  static const Color surfaceContainer = Color(0xFFF2F2F0);
  static const Color surfaceContainerHigh = Color(0xFFEDEDEA);
  static const Color surfaceContainerHighest = Color(0xFFE8E8E4);
  static const Color shadow = Color(0xFF1A1A1A);
}

/// Publishes the palette so widgets can respect theme overrides.
@immutable
class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  const AppColorsExtension({
    this.primary = AppColors.primary,
    this.primaryPressed = AppColors.primaryPressed,
    this.onPrimary = AppColors.onPrimary,
    this.onSurface = AppColors.onSurface,
    this.onSurfaceVariant = AppColors.onSurfaceVariant,
    this.onDisabled = AppColors.onDisabled,
    this.outline = AppColors.outline,
    this.outlineVariant = AppColors.outlineVariant,
    this.error = AppColors.error,
    this.surface = AppColors.surface,
    this.surfaceContainerLow = AppColors.surfaceContainerLow,
    this.surfaceContainer = AppColors.surfaceContainer,
    this.surfaceContainerHigh = AppColors.surfaceContainerHigh,
    this.surfaceContainerHighest = AppColors.surfaceContainerHighest,
    this.shadow = AppColors.shadow,
  });

  static const AppColorsExtension light = AppColorsExtension();

  final Color primary;
  final Color primaryPressed;
  final Color onPrimary;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color onDisabled;
  final Color outline;
  final Color outlineVariant;
  final Color error;
  final Color surface;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color shadow;

  @override
  AppColorsExtension copyWith({
    Color? primary,
    Color? primaryPressed,
    Color? onPrimary,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? onDisabled,
    Color? outline,
    Color? outlineVariant,
    Color? error,
    Color? surface,
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? surfaceContainerHighest,
    Color? shadow,
  }) {
    return AppColorsExtension(
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      onPrimary: onPrimary ?? this.onPrimary,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      onDisabled: onDisabled ?? this.onDisabled,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      error: error ?? this.error,
      surface: surface ?? this.surface,
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppColorsExtension lerp(AppColorsExtension? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColorsExtension(
      primary: mix(primary, other.primary),
      primaryPressed: mix(primaryPressed, other.primaryPressed),
      onPrimary: mix(onPrimary, other.onPrimary),
      onSurface: mix(onSurface, other.onSurface),
      onSurfaceVariant: mix(onSurfaceVariant, other.onSurfaceVariant),
      onDisabled: mix(onDisabled, other.onDisabled),
      outline: mix(outline, other.outline),
      outlineVariant: mix(outlineVariant, other.outlineVariant),
      error: mix(error, other.error),
      surface: mix(surface, other.surface),
      surfaceContainerLow: mix(surfaceContainerLow, other.surfaceContainerLow),
      surfaceContainer: mix(surfaceContainer, other.surfaceContainer),
      surfaceContainerHigh: mix(
        surfaceContainerHigh,
        other.surfaceContainerHigh,
      ),
      surfaceContainerHighest: mix(
        surfaceContainerHighest,
        other.surfaceContainerHighest,
      ),
      shadow: mix(shadow, other.shadow),
    );
  }
}
