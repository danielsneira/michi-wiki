import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/ui/atoms/photo_illustration.dart';
import 'package:michi_wiki/shared/ui/molecules/card_foot.dart';

/// The card's shape with no data in it: header bar, photo block and foot bar on
/// the card plane, all of them static.
///
/// Its height matches a real card carrying a two-line name — the tallest a card
/// gets — so the grid does not jump when the data lands. Static on purpose: a
/// pulsing shimmer is forbidden, and the photo block carries the same cat the
/// empty-photo placeholder uses.
class BreedCardSkeleton extends StatelessWidget {
  const BreedCardSkeleton({super.key});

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
            // Same insets as the card header, so the bar starts where the name will.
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
              // The same reservation the card makes, so the two stay level.
              height: CardFoot.height(context),
              child: ColoredBox(color: block),
            ),
          ),
          SizedBox(height: spacing.space16),
        ],
      ),
    );
  }

  /// Height of the header block: the engine's own measurement of an
  /// [AppSpacing.cardNameMaxLines] title, or the touch target when that is taller.
  ///
  /// Measured with a [TextPainter] instead of multiplying `fontSize` by `height`,
  /// because line boxes are the layout engine's call.
  static double _headerHeight(BuildContext context, TextStyle title) {
    final painter = TextPainter(
      // An overflowing box forces every word onto its own line, and `maxLines`
      // keeps exactly the count the header shows; only line boxes matter.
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

/// Width of the header bar, as a multiple of `space16`: never the full width of the
/// card.
const double _headerBarWidthRatio = 4.5;
