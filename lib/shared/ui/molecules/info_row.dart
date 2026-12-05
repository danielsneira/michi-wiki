import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

/// How an [InfoRow] arranges its label and value.
enum InfoRowLayout {
  /// Label above value: the card foot column.
  stacked,

  /// Label left, value right, one [AppSpacing.dataRowHeight] row with the
  /// data-row hairline: the detail sheet row.
  inline,
}

/// A `label: value` pair that always draws its row.
///
/// A missing value degrades the **value**, never the structure: null or empty
/// renders [AppStrings.emptyValue] and the row keeps its height.
class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.label,
    required this.value,
    this.layout = InfoRowLayout.stacked,
    super.key,
  });

  /// Field label, already localized by the caller.
  final String label;

  /// Raw value; null or empty becomes [AppStrings.emptyValue].
  final String? value;

  /// Arrangement of label and value.
  final InfoRowLayout layout;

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

    final current = value ?? '';
    final hasValue = current.isNotEmpty;
    final labelText = Text(
      label,
      style: typography.label.copyWith(color: colors.onSurfaceVariant),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final valueText = Text(
      hasValue ? current : AppStrings.emptyValue,
      style: typography.bodySmall.copyWith(
        color: hasValue ? colors.onSurface : colors.onSurfaceVariant,
      ),
      maxLines: 2,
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
