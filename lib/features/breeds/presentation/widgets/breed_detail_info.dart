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
/// Every row is always drawn. A missing value degrades the value, never the
/// structure, and `lifeSpan` is shown exactly as the payload carries it.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.space16,
            spacing.space16,
            spacing.space16,
            0,
          ),
          child: Text(
            _descriptionOf(breed),
            style: typography.body.copyWith(color: colors.onSurface),
          ),
        ),
        const SizedBox(height: AppSpacing.space32),
        InfoRow(
          label: AppStrings.nameLabel,
          value: breed.name,
          layout: InfoRowLayout.inline,
        ),
        InfoRow(
          label: AppStrings.detailCountryLabel,
          value: breed.origin,
          layout: InfoRowLayout.inline,
        ),
        InfoRow(
          label: AppStrings.intelligenceLabel,
          value: breed.intelligence?.toString(),
          layout: InfoRowLayout.inline,
        ),
        InfoRow(
          label: AppStrings.adaptabilityLabel,
          value: breed.adaptability?.toString(),
          layout: InfoRowLayout.inline,
        ),
        InfoRow(
          label: AppStrings.lifeSpanLabel,
          value: breed.lifeSpan,
          layout: InfoRowLayout.inline,
        ),
        SizedBox(height: spacing.space24),
      ],
    );
  }
}
