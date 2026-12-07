import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/ui/atoms/photo_illustration.dart';

/// The card's shape with no data in it: header bar, photo block and foot bar on
/// the card plane, all of them static (design system §6).
///
/// It exists so the list never shows a spinner where the structure is already
/// known, and its height matches a real [BreedCard] carrying a two-line name —
/// the tallest a card gets — so the grid does not jump when the data lands.
///
/// «Skeleton» here means a static structure, never an animation: design system §5
/// forbids the pulsing shimmer. The photo block carries the same static cat the
/// empty-photo placeholder uses, so the reserved plane never reads as a photo
/// that already loaded.
class BreedCardSkeleton extends StatelessWidget {
  const BreedCardSkeleton({super.key});

  /// Key of the photo block, so a test can address the cat it carries.
  static const Key photoKey = Key('breed-card-skeleton-photo');

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();
    final block = colors.surfaceContainerHigh;

    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(spacing.radiusMedium),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // Same insets as the card header, so the title bar starts where the
            // name will start.
            padding: EdgeInsets.fromLTRB(
              spacing.space16,
              spacing.space16,
              spacing.space8,
              0,
            ),
            child: SizedBox(
              height: _headerHeight(context, typography.title),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  height: spacing.space16,
                  width: spacing.space16 * _headerBarWidthRatio,
                  child: ColoredBox(color: block),
                ),
              ),
            ),
          ),
          SizedBox(height: spacing.space8),
          const AspectRatio(
            aspectRatio: AppSpacing.cardPhotoAspect,
            child: PhotoIllustration(planeKey: photoKey),
          ),
          SizedBox(height: spacing.space16),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: spacing.space16),
            child: SizedBox(
              height: AppSpacing.dataRowHeight,
              child: ColoredBox(color: block),
            ),
          ),
          SizedBox(height: spacing.space16),
        ],
      ),
    );
  }

  /// Height of the header block: the engine's own measurement of an
  /// [AppSpacing.cardNameMaxLines] title, or the touch target when that is
  /// taller — exactly what the card's header `Row` resolves to.
  ///
  /// It is measured with a [TextPainter] instead of multiplying `fontSize` by
  /// `height`, because line boxes are the layout engine's call: the skeleton and
  /// the card have to agree to the pixel, whatever the font resolves to.
  static double _headerHeight(BuildContext context, TextStyle title) {
    final painter = TextPainter(
      // An overflowing box forces every word onto its own line, and `maxLines`
      // keeps exactly the count the header shows; only the line boxes matter.
      text: TextSpan(text: _headerProbeText, style: title),
      maxLines: AppSpacing.cardNameMaxLines,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: 0);
    final titleHeight = painter.height;
    painter.dispose();
    return math.max(titleHeight, AppSpacing.touchTargetMin);
  }
}

/// Text whose wrapping is irrelevant: only its line boxes are measured.
const String _headerProbeText = 'Breed';

/// Width of the header bar, as a multiple of `space16`: a bar, not a line of
/// text, and never the full width of the card.
const double _headerBarWidthRatio = 4.5;
