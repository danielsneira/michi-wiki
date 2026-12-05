import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';

/// The scrollable breed grid: 1, 2 or 3 columns depending on the logical width
/// (FR-9 breakpoints), each card keeping the design system `3:2` photo.
///
/// Rows are chunked by the column count and laid out at their intrinsic height.
/// A fixed `mainAxisExtent` would be a guess that overflows as soon as a name
/// wraps or the text scale grows; `SliverList` keeps the lazy building a
/// 107-card list needs, so photos are only built for the rows on screen.
///
/// The scroll view and its slivers are the same on both platforms: the pull to
/// refresh affordance is the only piece [AppRefreshControl] adapts.
class BreedGrid extends StatelessWidget {
  const BreedGrid({
    required this.breeds,
    required this.imageFactory,
    required this.onOpen,
    required this.onMore,
    required this.onRefresh,
    super.key,
  });

  /// The scroll view, addressed by tests that need to scroll the list.
  static const Key scrollKey = Key('landing-breed-grid');

  /// Breeds in repository order.
  final List<Breed> breeds;

  /// Image factory read from `networkImageFactoryProvider` by the screen.
  final NetworkImageFactory imageFactory;

  /// Called when a card is tapped.
  final void Function(Breed breed) onOpen;

  /// Called when `Más...` is tapped.
  final void Function(Breed breed) onMore;

  /// Pull to refresh. The screen wires it to the same single load.
  final Future<void> Function() onRefresh;

  /// `compact` → 1 column, `medium` → 2, `expanded` → 3.
  static int columnsFor(double logicalWidth) {
    if (logicalWidth < AppSpacing.breakpointCompactMax) return 1;
    if (logicalWidth < AppSpacing.breakpointMediumMax) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = columnsFor(constraints.maxWidth);
        final rowCount = (breeds.length / columns).ceil();
        return AppRefreshControl(
          scrollKey: scrollKey,
          onRefresh: onRefresh,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                spacing.space16,
                spacing.space8,
                spacing.space16,
                spacing.space24,
              ),
              sliver: SliverList.separated(
                itemCount: rowCount,
                separatorBuilder: (context, index) =>
                    SizedBox(height: spacing.space24),
                itemBuilder: (context, rowIndex) => _BreedRow(
                  breeds: breeds,
                  rowIndex: rowIndex,
                  columns: columns,
                  gap: spacing.space24,
                  imageFactory: imageFactory,
                  onOpen: onOpen,
                  onMore: onMore,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One grid row: at most [columns] cards, each one an equal share of the width.
class _BreedRow extends StatelessWidget {
  const _BreedRow({
    required this.breeds,
    required this.rowIndex,
    required this.columns,
    required this.gap,
    required this.imageFactory,
    required this.onOpen,
    required this.onMore,
  });

  final List<Breed> breeds;
  final int rowIndex;
  final int columns;
  final double gap;
  final NetworkImageFactory imageFactory;
  final void Function(Breed breed) onOpen;
  final void Function(Breed breed) onMore;

  @override
  Widget build(BuildContext context) {
    final start = rowIndex * columns;
    final rowBreeds = breeds.sublist(
      start,
      math.min(start + columns, breeds.length),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var column = 0; column < columns; column++) ...[
          if (column > 0) SizedBox(width: gap),
          Expanded(
            child: column < rowBreeds.length
                ? BreedCard(
                    breed: rowBreeds[column],
                    imageFactory: imageFactory,
                    onOpen: onOpen,
                    onMore: onMore,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}
