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

/// Rows are laid out at their intrinsic height: a fixed `mainAxisExtent` overflows
/// as soon as a name wraps or the text scale grows. Pagination is guarded by the
/// **state**, never a local flag: two sources of truth ask for the same page twice.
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

  /// Addressed by tests that need to scroll the list.
  static const Key scrollKey = Key('landing-breed-grid');

  /// Roughly a screen of one-column cards from the end.
  static const int loadMoreThreshold = 3;

  final List<Breed> breeds;

  final bool hasMore;

  /// A second request would waste one of the ten the free plan allows per minute.
  final bool isLoadingMore;

  final Future<void> Function() onLoadMore;

  final NetworkImageFactory imageFactory;

  final void Function(Breed breed) onOpen;

  final void Function(Breed breed) onMore;

  final Future<void> Function() onRefresh;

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
            if (isLoadingMore && hasMore)
              SliverToBoxAdapter(child: _SkeletonFooter(spacing: spacing)),
          ],
        );
      },
    );
  }

  /// The write happens after the frame: the build that discovered the proximity
  /// must not mutate the state it is reading.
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

class _SkeletonFooter extends StatelessWidget {
  const _SkeletonFooter({required this.spacing});

  final AppSpacingExtension spacing;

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

/// Only a resolved `false` turns the warmer on: a `precacheImage` cannot be
/// cancelled, so warming before the platform answers spends data under power save.
bool _allowsPrefetch(AsyncValue<bool> powerSaveMode) {
  if (powerSaveMode.isLoading) return false;
  return !(powerSaveMode.value ?? false);
}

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
                    // The next card in reading order, in this row or opening the next.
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

  String? _nextImageUrl(int index) {
    final next = index + 1;
    if (next >= breeds.length) return null;
    return breeds[next].imageUrl;
  }
}
