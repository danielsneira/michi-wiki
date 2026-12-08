import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/ui/molecules/info_row.dart';

/// Height a full card foot takes: a label, `space4`, and the value lines
/// [InfoRow.stackedValueMaxLines] keeps — or [AppSpacing.dataRowHeight] when
/// those two blocks fit inside it.
///
/// Measured with the engine instead of multiplying `fontSize` by `height`,
/// because line boxes are the engine's call. A foot with nothing to draw reserves
/// this height, and the skeleton draws its foot block at the same one, so a grid
/// row keeps one height at any text scale.
abstract final class CardFoot {
  static double height(BuildContext context) {
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();

    double lineHeight(TextStyle style, {required int maxLines}) {
      final painter = TextPainter(
        text: TextSpan(text: _probeText, style: style),
        maxLines: maxLines,
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: 0);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final natural =
        lineHeight(typography.label, maxLines: 1) +
        spacing.space4 +
        lineHeight(
          typography.bodySmall,
          maxLines: InfoRow.stackedValueMaxLines,
        );
    return math.max(natural, AppSpacing.dataRowHeight);
  }
}

/// Two words: a zero-width layout forces one per line, so the painter returns
/// exactly the line boxes a value can take.
const String _probeText = 'Breed Breed';
