import 'package:material_ui/material_ui.dart';

/// The only color literals in the repo: ginger tabby on cream.
///
/// `primary` and `surface` are the two values the user decided; every other token
/// is derived from them. Every text/surface pair clears 4.5:1, except
/// `onDisabled`, which a disabled state exempts (WCAG).
abstract final class AppColors {
  /// Ginger deep: accent of primary actions, `More...` when pressed and focus.
  static const Color primary = Color(0xFF9B4A1C);

  /// `primary` darkened along the same hue: the only shift allowed on press.
  static const Color primaryPressed = Color(0xFF7A3814);

  /// Paper on ginger.
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Pupil brown: the main text color.
  static const Color onSurface = Color(0xFF2C1F18);

  /// `onSurface` lightened along the same warm hue, for labels and metadata.
  static const Color onSurfaceVariant = Color(0xFF644C3D);

  /// Muted warm tone for disabled text and icons; exempt from 4.5:1 by state.
  static const Color onDisabled = Color(0xFFA8917C);

  /// Warm outline for the focus ring and neutral icons, legible as text too.
  static const Color outline = Color(0xFF7B5F4D);

  /// Ghost border: `primary` at 12%, so the hairline reads warm on cream.
  static const Color outlineVariant = Color(0x1F9B4A1C);

  /// The only error chroma.
  static const Color error = Color(0xFFB3261E);

  /// Cream: base plane of splash, landing and detail.
  static const Color surface = Color(0xFFFFF4E6);

  /// Cream tier 1: breed cards and the search field.
  static const Color surfaceContainerLow = Color(0xFFFDF0E0);

  /// Cream tier 2: detail top bar, grouped blocks.
  static const Color surfaceContainer = Color(0xFFFAEBDA);

  /// Cream tier 3: disabled controls and loading placeholders.
  static const Color surfaceContainerHigh = Color(0xFFF7E6D4);

  /// Cream tier 4: pressed card. The ramp stops here on purpose: a darker step
  /// would drop `More...` below 4.5:1 on a pressed card.
  static const Color surfaceContainerHighest = Color(0xFFF4E1CE);

  /// Eye green, deepened inside the same hue so it can carry text and state.
  static const Color secondary = Color(0xFF30601D);

  /// Ambient shadow follows `onSurface`, so the tint stays warm on cream.
  static const Color shadow = Color(0xFF2C1F18);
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
    this.secondary = AppColors.secondary,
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
  final Color secondary;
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
    Color? secondary,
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
      secondary: secondary ?? this.secondary,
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
      secondary: mix(secondary, other.secondary),
      shadow: mix(shadow, other.shadow),
    );
  }
}
