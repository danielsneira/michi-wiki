import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/molecules/info_row.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The breed card: header with the name and `Más...`, the photo, then the
/// origin and intelligence columns.
///
/// Everything arrives by constructor — the card reads no provider, so it mounts
/// without a `ProviderScope`.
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

  /// The breed rendered by this card.
  final Breed breed;

  /// Injected image factory, propagated to the photo atom.
  final NetworkImageFactory imageFactory;

  /// Called when the card itself is tapped.
  final void Function(Breed breed) onOpen;

  /// Called when the `Más...` action is tapped.
  final void Function(Breed breed) onMore;

  /// Photo of the next card in reading order, forwarded to the atom.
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

    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(spacing.radiusMedium),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // Design system §5: `impacto liviano al abrir una tarjeta`. Fired
          // before the action, so the feedback confirms the touch itself and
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
                        // count, so the stand-in and the card stay the same
                        // height.
                        maxLines: AppSpacing.cardNameMaxLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  // The text button already exposes the button role and the
                  // `Más...` label; it is never merged into the card's node.
                  TextButton(
                    onPressed: () {
                      // Design system §5: `impacto liviano… al presionar Más...`.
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
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InfoRow(
                      label: AppStrings.originLabel,
                      value: breed.origin,
                    ),
                  ),
                  SizedBox(width: spacing.space16),
                  Expanded(
                    child: InfoRow(
                      label: AppStrings.intelligenceLabel,
                      value: breed.intelligence?.toString(),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: spacing.space16),
          ],
        ),
      ),
    );
  }
}
