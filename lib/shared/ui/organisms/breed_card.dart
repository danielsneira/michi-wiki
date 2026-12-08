import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/molecules/card_foot.dart';
import 'package:michi_wiki/shared/ui/molecules/info_row.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The breed card: header with the name and `More...`, the photo, then the origin
/// and temperament columns. Everything arrives by constructor — the card reads no
/// provider, so it mounts without a `ProviderScope`.
///
/// Temperament is the second foot cell because it is present in every breed the
/// free plan returns, while the 1–5 scores are not; intelligence stays detail data.
class BreedCard extends StatelessWidget {
  const BreedCard({
    required this.breed,
    required this.imageFactory,
    required this.onOpen,
    required this.onMore,
    this.nextImageUrl,
    this.prefetchNext = false,
    super.key,
  });

  final Breed breed;

  final NetworkImageFactory imageFactory;

  final void Function(Breed breed) onOpen;

  final void Function(Breed breed) onMore;

  final String? nextImageUrl;

  /// Whether the atom may warm [nextImageUrl]; the grid decides.
  final bool prefetchNext;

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

    // A cell without a value is not drawn: the surviving one takes the full width.
    final footRows = <Widget>[
      if (InfoRow.hasValue(breed.origin))
        InfoRow(label: AppStrings.originLabel, value: breed.origin),
      if (InfoRow.hasValue(breed.temperament))
        InfoRow(label: AppStrings.temperamentLabel, value: breed.temperament),
    ];

    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(spacing.radiusMedium),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // Fired before the action: the feedback confirms the touch itself and
          // never depends on what the screen does next.
          unawaited(HapticFeedback.lightImpact());
          onOpen(breed);
        },
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(colors.surfaceContainerHighest),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.space16,
                spacing.space16,
                spacing.space8,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    // One node for the name, marked as the card's heading: the
                    // screen reader reads the breed, not a word at a time.
                    child: Semantics(
                      container: true,
                      header: true,
                      label: breed.name,
                      excludeSemantics: true,
                      child: Text(
                        breed.name,
                        style: typography.title.copyWith(
                          color: colors.onSurface,
                        ),
                        // The skeleton measures its header against this same
                        // count.
                        maxLines: AppSpacing.cardNameMaxLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  // The text button exposes its own role and label; it is never
                  // merged into the card's node.
                  TextButton(
                    onPressed: () {
                      unawaited(HapticFeedback.lightImpact());
                      onMore(breed);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: colors.onSurfaceVariant,
                      minimumSize: const Size(0, AppSpacing.touchTargetMin),
                      padding: EdgeInsets.symmetric(horizontal: spacing.space8),
                      textStyle: typography.action,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          spacing.radiusSmall,
                        ),
                      ),
                    ),
                    child: const Text(AppStrings.moreActionLabel),
                  ),
                ],
              ),
            ),
            SizedBox(height: spacing.space8),
            AspectRatio(
              aspectRatio: AppSpacing.cardPhotoAspect,
              child: AppNetworkImage(
                imageUrl: breed.imageUrl,
                imageFactory: imageFactory,
                nextImageUrl: nextImageUrl,
                prefetchNext: prefetchNext,
              ),
            ),
            SizedBox(height: spacing.space16),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.space16),
              // No cell means no foot row at all, but the space a full row takes is
              // reserved: the card keeps the grid height of the card beside it.
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: CardFoot.height(context),
                ),
                child: footRows.isEmpty
                    ? const SizedBox(width: double.infinity)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (
                            var index = 0;
                            index < footRows.length;
                            index++
                          ) ...[
                            if (index > 0) SizedBox(width: spacing.space16),
                            Expanded(child: footRows[index]),
                          ],
                        ],
                      ),
              ),
            ),
            SizedBox(height: spacing.space16),
          ],
        ),
      ),
    );
  }
}
