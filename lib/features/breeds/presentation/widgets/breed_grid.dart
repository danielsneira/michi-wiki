import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/platform/power_save_service.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';
import 'package:michi_wiki/shared/ui/atoms/breed_card_skeleton.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';

/// The scrollable breed grid: 1, 2 or 3 columns depending on the logical width
/// (FR-9 breakpoints) and the orientation, each card keeping the design system
/// `3:2` photo.
///
/// Rows are chunked by the column count and laid out at their intrinsic height.
/// A fixed `mainAxisExtent` would be a guess that overflows as soon as a name
/// wraps or the text scale grows; `SliverList` keeps the lazy building a
/// 107-card list needs, so photos are only built for the rows on screen.
///
/// The scroll view and its slivers are the same on both platforms: the pull to
/// refresh affordance is the only piece [AppRefreshControl] adapts.
///
/// Pagination is driven from the row builder (PR-19): when the last built row
/// leaves [loadMoreThreshold] items or fewer behind, [onLoadMore] runs once the
/// frame is done. The guard is the **state** ([hasMore] and [isLoadingMore]),
/// never a local flag: two sources of truth is exactly how a list requests the
/// same page twice.
///
/// The grid is the one piece that knows the device power-save state: while the
/// platform reports power save, or until it answers at all, the cards paint
/// their photo and stop warming the next one.
class BreedGrid extends ConsumerWidget {
  const BreedGrid({
    required this.breeds,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
    required this.imageFactory,
    required this.onOpen,
    required this.onMore,
    required this.onRefresh,
    super.key,
  });

  /// The scroll view, addressed by tests that need to scroll the list.
  static const Key scrollKey = Key('landing-breed-grid');

  /// How many items may be left behind the built row before the next page is
  /// asked for. Three is roughly a screen of one column cards away from the
  /// end: enough to have the page by the time the reader gets there.
  static const int loadMoreThreshold = 3;

  /// Breeds in repository order.
  final List<Breed> breeds;

  /// Whether the server reported at least one more page.
  final bool hasMore;

  /// Whether a page is already in flight: a second request here would spend one
  /// of the ten the free plan allows per minute for nothing.
  final bool isLoadingMore;

  /// Asks for the next page. The screen wires it to `loadMore()`; the notifier
  /// guards it too, so a stray call is a no-op.
  final Future<void> Function() onLoadMore;

  /// Image factory read from `networkImageFactoryProvider` by the screen.
  final NetworkImageFactory imageFactory;

  /// Called when a card is tapped.
  final void Function(Breed breed) onOpen;

  /// Called when `Más...` is tapped.
  final void Function(Breed breed) onMore;

  /// Pull to refresh. The screen wires it to the same single load.
  final Future<void> Function() onRefresh;

  /// Columns for a portrait viewport of [logicalWidth]. The orientation floor
  /// of PR-19 lives in [AppSpacing.listColumns], which `build` applies.
  static int columnsFor(double logicalWidth) => AppSpacing.listColumns(
    logicalWidth: logicalWidth,
    orientation: Orientation.portrait,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final prefetchNext = _allowsPrefetch(ref.watch(powerSaveModeProvider));
    final orientation = MediaQuery.orientationOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = AppSpacing.listColumns(
          logicalWidth: constraints.maxWidth,
          orientation: orientation,
        );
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
                itemBuilder: (context, rowIndex) {
                  _requestNextPageIfNearEnd(context, rowIndex, columns);
                  return _BreedRow(
                    breeds: breeds,
                    rowIndex: rowIndex,
                    columns: columns,
                    gap: spacing.space24,
                    imageFactory: imageFactory,
                    prefetchNext: prefetchNext,
                    onOpen: onOpen,
                    onMore: onMore,
                  );
                },
              ),
            ),
            // The page in flight: the list keeps its structure with three
            // skeleton cards instead of a spinner that hides it.
            if (isLoadingMore && hasMore)
              SliverToBoxAdapter(child: _SkeletonFooter(spacing: spacing)),
          ],
        );
      },
    );
  }

  /// Asks for the next page when the row being built leaves
  /// [loadMoreThreshold] items or fewer behind.
  ///
  /// The write happens after the frame: the build that discovered the proximity
  /// must not mutate the state it is reading. Both guards come from the state,
  /// so a page already in flight is never requested twice and a finished list is
  /// never asked again.
  void _requestNextPageIfNearEnd(
    BuildContext context,
    int rowIndex,
    int columns,
  ) {
    if (!hasMore || isLoadingMore) return;
    final remaining = breeds.length - (rowIndex + 1) * columns;
    if (remaining > loadMoreThreshold) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      unawaited(onLoadMore());
    });
  }
}

/// Three skeleton cards where the next page will land.
class _SkeletonFooter extends StatelessWidget {
  const _SkeletonFooter({required this.spacing});

  final AppSpacingExtension spacing;

  /// The design system asks for three per batch (PR-19).
  static const int _cardCount = 3;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.space16,
        0,
        spacing.space16,
        spacing.space24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < _cardCount; index++) ...[
            if (index > 0) SizedBox(height: spacing.space24),
            const BreedCardSkeleton(),
          ],
        ],
      ),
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
