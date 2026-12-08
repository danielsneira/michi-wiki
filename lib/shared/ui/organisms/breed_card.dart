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
    final style = _styleOf(context);

    return Material(
      color: style.colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(style.spacing.radiusMedium),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // Fired before the action: the feedback confirms the touch itself and
          // never depends on what the screen does next.
          unawaited(HapticFeedback.lightImpact());
          onOpen(breed);
        },
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(
          style.colors.surfaceContainerHighest,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(breed: breed, onMore: onMore),
            SizedBox(height: style.spacing.space8),
            _CardPhoto(
              imageUrl: breed.imageUrl,
              imageFactory: imageFactory,
              nextImageUrl: nextImageUrl,
              prefetchNext: prefetchNext,
            ),
            SizedBox(height: style.spacing.space16),
            _CardFootRow(breed: breed),
            SizedBox(height: style.spacing.space16),
          ],
        ),
      ),
    );
  }
}

/// Name and `More...`: the row above the photo.
class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.breed, required this.onMore});

  final Breed breed;

  final void Function(Breed breed) onMore;

  @override
  Widget build(BuildContext context) {
    final style = _styleOf(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        style.spacing.space16,
        style.spacing.space16,
        style.spacing.space8,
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
                style: style.typography.title.copyWith(
                  color: style.colors.onSurface,
                ),
                // The skeleton measures its header against this same count.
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
              foregroundColor: style.colors.onSurfaceVariant,
              minimumSize: const Size(0, AppSpacing.touchTargetMin),
              padding: EdgeInsets.symmetric(horizontal: style.spacing.space8),
              textStyle: style.typography.action,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(style.spacing.radiusSmall),
              ),
            ),
            child: const Text(AppStrings.moreActionLabel),
          ),
        ],
      ),
    );
  }
}

/// The fixed photo box: a breed without an image keeps the same height.
class _CardPhoto extends StatelessWidget {
  const _CardPhoto({
    required this.imageUrl,
    required this.imageFactory,
    required this.prefetchNext,
    this.nextImageUrl,
  });

  final String? imageUrl;

  final NetworkImageFactory imageFactory;

  final String? nextImageUrl;

  final bool prefetchNext;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: AppSpacing.cardPhotoAspect,
      child: AppNetworkImage(
        imageUrl: imageUrl,
        imageFactory: imageFactory,
        nextImageUrl: nextImageUrl,
        prefetchNext: prefetchNext,
      ),
    );
  }
}

/// The foot cells. A cell without a value is not drawn, but the space a full row
/// takes is reserved, so the card keeps the grid height of the card beside it.
class _CardFootRow extends StatelessWidget {
  const _CardFootRow({required this.breed});

  final Breed breed;

  @override
  Widget build(BuildContext context) {
    final spacing = _styleOf(context).spacing;

    // A cell without a value is not drawn: the surviving one takes the full width.
    final cells = <Widget>[
      if (InfoRow.hasValue(breed.origin))
        InfoRow(label: AppStrings.originLabel, value: breed.origin),
      if (InfoRow.hasValue(breed.temperament))
        InfoRow(label: AppStrings.temperamentLabel, value: breed.temperament),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.space16),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: CardFoot.height(context)),
        child: cells.isEmpty
            ? const SizedBox(width: double.infinity)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < cells.length; index++) ...[
                    if (index > 0) SizedBox(width: spacing.space16),
                    Expanded(child: cells[index]),
                  ],
                ],
              ),
      ),
    );
  }
}

/// The three token sets the card draws with, resolved once per build.
typedef _CardStyle = ({
  AppColorsExtension colors,
  AppSpacingExtension spacing,
  AppTypographyExtension typography,
});

_CardStyle _styleOf(BuildContext context) => (
  colors:
      Theme.of(context).extension<AppColorsExtension>() ??
      AppColorsExtension.light,
  spacing:
      Theme.of(context).extension<AppSpacingExtension>() ??
      AppSpacingExtension.standard,
  typography:
      Theme.of(context).extension<AppTypographyExtension>() ??
      AppTypographyExtension.standard(),
);
