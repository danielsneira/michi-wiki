import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Spacing, radii, layout sizes and breakpoints (design system section 2).
abstract final class AppSpacing {
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;

  static const double radiusSmall = 8;
  static const double radiusMedium = 12;
  static const double cardRadius = radiusMedium;

  static const double controlHeight = 48;
  static const double touchTargetMin = 44;
  static const double topBarHeight = 56;
  static const double dataRowHeight = 48;
  static const double cardPhotoAspect = 3 / 2;

  /// Lines the card title keeps before it ellipsizes (design system §6).
  ///
  /// The skeleton measures its header against this many lines because that is
  /// the tallest a real card gets; sharing the number is what keeps the two in
  /// step when the type scale moves.
  static const int cardNameMaxLines = 2;

  /// Columns of the breed list, lowest first (PR-19).
  ///
  /// The width decides the grid and landscape raises the floor to
  /// [landscapeColumnsFloor], so a compact phone on its side gets two columns
  /// instead of one while tablets keep the count their width already gave them.
  static const int portraitColumnsFloor = 1;
  static const int landscapeColumnsFloor = 2;

  static const double detailImageFraction = 0.5;
  static const double detailImageFractionLandscape = 0.4;
  static const double detailImageMax = 360;
  static const double detailImageMaxLandscape = 280;
  static const double detailInfoMin = 200;

  static const double breakpointCompactMax = 600;
  static const double breakpointMediumMax = 1024;

  static const double focusRingWidth = 2;
  static const double focusRingOffset = 2;
  static const double shadowBlur = 24;
  static const double shadowOpacity = 0.04;

  /// Close glyph of the search field's clear control (design system 6).
  static const double clearIconSize = 16;

  /// Columns of the list for a viewport of [logicalWidth] in [orientation].
  ///
  /// The rule is `max(width, orientation floor)`: a landscape phone of 568
  /// logical pixels is still `compact`, so without the floor it would fall back
  /// to a single very wide card.
  static int listColumns({
    required double logicalWidth,
    required Orientation orientation,
  }) {
    final floor = orientation == Orientation.landscape
        ? landscapeColumnsFloor
        : portraitColumnsFloor;
    return math.max(columnsForWidth(logicalWidth), floor);
  }

  /// `compact` (<600) → 1 column, `medium` (600–1024 inclusive) → 2,
  /// `expanded` (>1024) → 3. Both edges of the medium range are inclusive, so
  /// 600 and 1024 logical pixels still lay out two columns.
  static int columnsForWidth(double logicalWidth) {
    if (logicalWidth < breakpointCompactMax) return 1;
    if (logicalWidth <= breakpointMediumMax) return 2;
    return 3;
  }
}

/// Publishes the spacing tokens so widgets can respect theme overrides.
@immutable
class AppSpacingExtension extends ThemeExtension<AppSpacingExtension> {
  const AppSpacingExtension({
    this.space4 = AppSpacing.space4,
    this.space8 = AppSpacing.space8,
    this.space16 = AppSpacing.space16,
    this.space20 = AppSpacing.space20,
    this.space24 = AppSpacing.space24,
    this.space32 = AppSpacing.space32,
    this.radiusSmall = AppSpacing.radiusSmall,
    this.radiusMedium = AppSpacing.radiusMedium,
  });

  static const AppSpacingExtension standard = AppSpacingExtension();

  final double space4;
  final double space8;
  final double space16;
  final double space20;
  final double space24;
  final double space32;
  final double radiusSmall;
  final double radiusMedium;

  @override
  AppSpacingExtension copyWith({
    double? space4,
    double? space8,
    double? space16,
    double? space20,
    double? space24,
    double? space32,
    double? radiusSmall,
    double? radiusMedium,
  }) {
    return AppSpacingExtension(
      space4: space4 ?? this.space4,
      space8: space8 ?? this.space8,
      space16: space16 ?? this.space16,
      space20: space20 ?? this.space20,
      space24: space24 ?? this.space24,
      space32: space32 ?? this.space32,
      radiusSmall: radiusSmall ?? this.radiusSmall,
      radiusMedium: radiusMedium ?? this.radiusMedium,
    );
  }

  @override
  AppSpacingExtension lerp(AppSpacingExtension? other, double t) {
    if (other == null) return this;
    double mix(double a, double b) => a + (b - a) * t;
    return AppSpacingExtension(
      space4: mix(space4, other.space4),
      space8: mix(space8, other.space8),
      space16: mix(space16, other.space16),
      space20: mix(space20, other.space20),
      space24: mix(space24, other.space24),
      space32: mix(space32, other.space32),
      radiusSmall: mix(radiusSmall, other.radiusSmall),
      radiusMedium: mix(radiusMedium, other.radiusMedium),
    );
  }
}
