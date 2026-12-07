import 'package:material_ui/material_ui.dart';

/// The only color literals in the repo (design system section 2).
///
/// PR-22 palette: ginger tabby on cream. `primary` and `surface` are the two
/// values the user decided; every other token is derived from them and carries
/// its reason inline. Contrast was measured with the WCAG relative-luminance
/// formula and the resulting table lives in `plans/design_system.md` section 2:
/// every text/surface pair clears 4.5:1, `onDisabled` is the only exemption
/// (a disabled state is exempt by WCAG).
abstract final class AppColors {
  /// Ginger deep. Accent of primary actions, `Más...` when pressed and focus.
  /// 5.70:1 on `surface`, 4.87:1 on the darkest container tier.
  static const Color primary = Color(0xFF9B4A1C);

  /// `primary` darkened along the same hue: the only shift allowed on press.
  /// 8.74:1 with `onPrimary` on top, so the label stays readable while pressed.
  static const Color primaryPressed = Color(0xFF7A3814);

  /// Paper on ginger. 6.19:1 on `primary`.
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Pupil brown. Main text: 14.69:1 on `surface`, 12.54:1 on the darkest tier.
  static const Color onSurface = Color(0xFF2C1F18);

  /// `onSurface` lightened along the same warm hue for labels and metadata.
  /// 7.32:1 on `surface` and 6.25:1 on the darkest tier, so it clears 4.5:1 on
  /// all five planes. The v1 cool gray `#5C5C5C` is gone with the neutral ramp.
  static const Color onSurfaceVariant = Color(0xFF644C3D);

  /// Muted warm tone for disabled text and icons. Exempt from 4.5:1 by state;
  /// it stays at 2.76:1 on `surface` and 2.46:1 on `surface_container_high`,
  /// the plane a disabled primary sits on, which is the v1 ratio (2.45:1).
  static const Color onDisabled = Color(0xFFA8917C);

  /// Warm outline for the focus ring and neutral icons. It doubles as an icon
  /// color, so it clears text-grade contrast too: 5.39:1 on `surface` and
  /// 4.60:1 on the darkest tier.
  static const Color outline = Color(0xFF7B5F4D);

  /// Ghost border: `primary` at 12% (`ghost_border_opacity`). Tinted with the
  /// accent so the hairline reads warm on cream instead of gray.
  static const Color outlineVariant = Color(0x1F9B4A1C);

  /// Unchanged: the only error chroma. 6.02:1 on `surface`, 5.14:1 on the
  /// darkest tier, and 6.54:1 with white on top of it.
  static const Color error = Color(0xFFB3261E);

  /// Cream. Base plane of splash, landing and detail.
  static const Color surface = Color(0xFFFFF4E6);

  /// Cream tier 1: breed cards and the search field.
  static const Color surfaceContainerLow = Color(0xFFFDF0E0);

  /// Cream tier 2: detail top bar, grouped blocks.
  static const Color surfaceContainer = Color(0xFFFAEBDA);

  /// Cream tier 3: disabled controls and loading placeholders.
  static const Color surfaceContainerHigh = Color(0xFFF7E6D4);

  /// Cream tier 4: pressed card. The ramp stops here on purpose: a darker
  /// step would drop `primary` below 4.5:1 on a pressed card's `Más...`
  /// (4.87:1 today, 4.10:1 with the earlier, wider ramp).
  static const Color surfaceContainerHighest = Color(0xFFF4E1CE);

  /// Eye green, deepened. The proposed `#6AA84F` measured 2.64:1 on cream, so
  /// it was darkened inside the same hue (102° -> 103°) to `#30601D`: 6.86:1 on
  /// `surface` and 5.86:1 on the darkest tier, so it can carry text and state.
  static const Color secondary = Color(0xFF30601D);

  /// Ambient shadow follows `onSurface`, so the 4% tint stays warm on cream.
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
