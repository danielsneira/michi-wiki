import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_empty_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_error_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The landing: a fixed search header and the scrollable breed grid below it.
///
/// It renders the single state of [breedsNotifierProvider]: the list and the
/// search are one state machine, so nothing here filters in memory and nothing
/// here knows a `page` or a `limit`. Typing writes the raw query; the request
/// leaves once [AppDurations.searchDebounce] stabilizes it. The search field and
/// the pull to refresh affordance come from `adaptive.dart`; both platform
/// branches read the same providers.
///
/// Pagination is the grid's: it asks for the next page when the row being built
/// leaves three items behind, guarded by the state's `hasMore` and
/// `isLoadingMore` (PR-19). A load — the first one, a search or the next page —
/// paints skeleton cards instead of a full screen spinner: the list structure is
/// already known, so hiding it would be a step backwards.
class LandingScreen extends ConsumerWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breeds = ref.watch(breedsNotifierProvider);
    final imageFactory = ref.watch(networkImageFactoryProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LandingSearchField(),
            Expanded(
              child: breeds.when(
                // A retry must show the skeleton again instead of the stale
                // error or list.
                skipLoadingOnRefresh: false,
                loading: () => _grid(
                  context,
                  ref,
                  imageFactory,
                  // Nothing on screen yet: the skeleton footer is the whole
                  // list for this frame.
                  breeds: const [],
                  hasMore: true,
                  isLoadingMore: true,
                ),
                error: (error, stackTrace) {
                  // A failed next page keeps the items it already had: only a
                  // failure with nothing to show takes the screen over.
                  final state = breeds.value;
                  if (state != null && state.items.isNotEmpty) {
                    return _grid(
                      context,
                      ref,
                      imageFactory,
                      breeds: state.items,
                      // Scrolling is not a retry. The proximity trigger reads
                      // `hasMore`, and an error state must not spend another
                      // request from the same scroll position: that would
                      // hammer the endpoint exactly when it asked for a pause
                      // (a `429` is the case). The way out is the pull gesture
                      // or a fresh load.
                      hasMore: false,
                      isLoadingMore: false,
                    );
                  }
                  return BreedsErrorState(error: error);
                },
                data: (state) => state.items.isEmpty
                    ? BreedsEmptyState(query: state.query)
                    : _grid(
                        context,
                        ref,
                        imageFactory,
                        breeds: state.items,
                        hasMore: state.hasMore,
                        isLoadingMore: state.isLoadingMore,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The grid, wired to the actions the state machine owns.
  ///
  /// The pull gesture waits for the reload, which clears the cache and reads
  /// page `0` again; a gesture that lands while a request is in flight is
  /// ignored inside `refresh()`, because the free plan answers `429` after ten
  /// requests per minute. The scroll trigger calls `loadMore()`, which is what
  /// makes the whole catalog reachable one page at a time.
  Widget _grid(
    BuildContext context,
    WidgetRef ref,
    NetworkImageFactory imageFactory, {
    required List<Breed> breeds,
    required bool hasMore,
    required bool isLoadingMore,
  }) {
    return BreedGrid(
      breeds: breeds,
      hasMore: hasMore,
      isLoadingMore: isLoadingMore,
      imageFactory: imageFactory,
      onLoadMore: () => ref.read(breedsNotifierProvider.notifier).loadMore(),
      onRefresh: () => ref.read(breedsNotifierProvider.notifier).refresh(),
      onOpen: (breed) => _openDetail(context, breed),
      onMore: (breed) => _openDetail(context, breed),
    );
  }

  static void _openDetail(BuildContext context, Breed breed) {
    unawaited(context.push(AppRoutes.breedDetail(breed.id)));
  }
}
