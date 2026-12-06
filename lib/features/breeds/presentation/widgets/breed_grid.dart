import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/platform/power_save_service.dart';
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
///
/// The grid is the one piece that knows the device power-save state: while the
/// platform reports power save, or until it answers at all, the cards paint
/// their photo and stop warming the next one.
class BreedGrid extends ConsumerWidget {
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

  /// `compact` (<600) → 1 column, `medium` (600–1024 inclusive) → 2,
  /// `expanded` (>1024) → 3. Both edges of the medium range are inclusive, so
  /// 600 and 1024 logical pixels still lay out two columns.
  static int columnsFor(double logicalWidth) {
    if (logicalWidth < AppSpacing.breakpointCompactMax) return 1;
    if (logicalWidth <= AppSpacing.breakpointMediumMax) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final prefetchNext = _allowsPrefetch(ref.watch(powerSaveModeProvider));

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
                  prefetchNext: prefetchNext,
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

/// Whether the warmer may run, given the power-save state.
///
/// Only a resolved `false` turns the warmth on. While the platform has not
/// answered, the grid waits: a `precacheImage` cannot be cancelled, so warming
/// before the answer arrives spends the device's data even when power save is
/// on. An error counts as allowed, because [PowerSaveService] already maps
/// every failure to `false` and an error state should not disable the
/// optimisation.
bool _allowsPrefetch(AsyncValue<bool> powerSaveMode) {
  if (powerSaveMode.isLoading) return false;
  return !(powerSaveMode.value ?? false);
}

/// One grid row: at most [columns] cards, each one an equal share of the width.
class _BreedRow extends StatelessWidget {
  const _BreedRow({
    required this.breeds,
    required this.rowIndex,
    required this.columns,
    required this.gap,
    required this.imageFactory,
    required this.prefetchNext,
    required this.onOpen,
    required this.onMore,
  });

  final List<Breed> breeds;
  final int rowIndex;
  final int columns;
  final double gap;
  final NetworkImageFactory imageFactory;
  final bool prefetchNext;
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
                    // The next card in reading order, whether it sits in this
                    // row or opens the next one.
                    nextImageUrl: _nextImageUrl(start + column),
                    prefetchNext: prefetchNext,
                    onOpen: onOpen,
                    onMore: onMore,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }

  /// Photo of the breed after the one at [index], or null at the last one.
  String? _nextImageUrl(int index) {
    final next = index + 1;
    if (next >= breeds.length) return null;
    return breeds[next].imageUrl;
  }
}
