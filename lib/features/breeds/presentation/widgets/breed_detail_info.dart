import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/ui/molecules/info_row.dart';

/// Tail the API appends to six real rows: comma-separated numeric ranges, the
/// columns that follow `description` in the payload shifted into it.
final RegExp _corruptedDescriptionTail = RegExp(
  r'(,\d+(\.\d+)?-\d+(\.\d+)?)+$',
);

/// The description as the reader should see it: without the corrupted tail.
///
/// Only this field is repaired. Every other field is either right or missing,
/// never shifted, so the rest of the payload stays exactly as it arrives.
String _descriptionOf(Breed breed) =>
    breed.description.replaceFirst(_corruptedDescriptionTail, '').trimRight();

/// The scrollable zone of the detail: the full description, then the data rows.
///
/// Nothing without a value is drawn (design system §6, PR-20): the description
/// block disappears with its `space3xl` separator, and a row without a value
/// does not exist, label included. `lifeSpan` is shown exactly as the payload
/// carries it.
class BreedDetailInfo extends StatelessWidget {
  const BreedDetailInfo({required this.breed, super.key});

  /// The breed rendered by this sheet.
  final Breed breed;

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

    final description = _descriptionOf(breed);
    final rows = <({String label, String? value})>[
      (label: AppStrings.nameLabel, value: breed.name),
      (label: AppStrings.detailCountryLabel, value: breed.origin),
      (
        label: AppStrings.intelligenceLabel,
        value: breed.intelligence?.toString(),
      ),
      (
        label: AppStrings.adaptabilityLabel,
        value: breed.adaptability?.toString(),
      ),
      (label: AppStrings.lifeSpanLabel, value: breed.lifeSpan),
    ].where((row) => InfoRow.hasValue(row.value)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (description.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.space16,
              spacing.space16,
              spacing.space16,
              0,
            ),
            child: Text(
              description,
              style: typography.body.copyWith(color: colors.onSurface),
            ),
          ),
        // The separator belongs to the pair: with no description to separate
        // from, it is not reserved either.
        if (description.isNotEmpty && rows.isNotEmpty)
          const SizedBox(height: AppSpacing.space32),
        if (description.isEmpty && rows.isNotEmpty)
          SizedBox(height: spacing.space16),
        for (final row in rows)
          InfoRow(
            label: row.label,
            value: row.value,
            layout: InfoRowLayout.inline,
          ),
        SizedBox(height: spacing.space24),
      ],
    );
  }
}
