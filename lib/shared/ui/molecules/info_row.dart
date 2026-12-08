import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

enum InfoRowLayout { stacked, inline }

/// A missing value hides the whole row —label included— instead of degrading the
/// value to a filler glyph: `Intelligence —` occupied a row to say there is no data.
/// [hasValue] is the single definition of "there is something to draw".
class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.label,
    required this.value,
    this.layout = InfoRowLayout.stacked,
    super.key,
  });

  final String label;

  final String? value;

  final InfoRowLayout layout;

  /// The card foot reserves a full row against this count, so a long value never
  /// resizes the grid row.
  static const int stackedValueMaxLines = 2;

  static bool hasValue(String? value) =>
      value != null && value.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final current = value;
    if (!hasValue(current)) return const SizedBox.shrink();

    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();

    final labelText = Text(
      label,
      style: typography.label.copyWith(color: colors.onSurfaceVariant),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final valueText = Text(
      current!,
      style: typography.bodySmall.copyWith(color: colors.onSurface),
      maxLines: stackedValueMaxLines,
      overflow: TextOverflow.ellipsis,
    );

    return switch (layout) {
      InfoRowLayout.stacked => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.dataRowHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            labelText,
            SizedBox(height: spacing.space4),
            valueText,
          ],
        ),
      ),
      InfoRowLayout.inline => Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.dataRowHeight),
        padding: EdgeInsets.symmetric(horizontal: spacing.space16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outlineVariant)),
        ),
        child: Row(
          children: [
            Expanded(child: labelText),
            SizedBox(width: spacing.space16),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                heightFactor: 1,
                child: valueText,
              ),
            ),
          ],
        ),
      ),
    };
  }
}
