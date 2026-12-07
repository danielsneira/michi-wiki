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
import 'package:michi_wiki/features/breeds/presentation/widgets/failure_notice.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The landing: a fixed search header and the scrollable breed grid below it.
///
/// It renders the single state of [breedsNotifierProvider]: the list and the
/// search are one state machine, so nothing here filters in memory and nothing
/// here knows a `page` or a `limit`. Typing writes the raw query and the request
/// leaves once `AppDurations.searchDebounce` stabilizes it.
///
/// A load — the first one, a search or the next page — paints skeleton cards
/// instead of a full screen spinner: the list structure is already known.
///
/// A failure is always visible. A first load, a search or a refresh replaces the
/// grid with [BreedsErrorState]; a failed **next page** keeps the list and paints
/// [FailureNotice] over it, because the items on screen are still worth reading.
/// The header never goes away, so the field keeps its text either way.
class LandingScreen extends ConsumerWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breeds = ref.watch(breedsNotifierProvider);
    final imageFactory = ref.watch(networkImageFactoryProvider);
    // A page that did not land rides on the state that already has items: a
    // load in flight owns the frame and hides the previous notice.
    final loadMoreError = breeds.isLoading ? null : breeds.value?.loadMoreError;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LandingSearchField(),
            if (loadMoreError != null) FailureNotice(error: loadMoreError),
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
                // A failure takes the screen over, whichever read it came
                // from. Keeping the items that were already there would show a
                // list that does not answer the query on screen, with no word
                // about why: that is a search that looks broken.
                error: (error, stackTrace) => BreedsErrorState(error: error),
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
  /// A pull gesture that lands while a request is in flight is ignored inside
  /// `refresh()`, because the free plan answers `429` after ten requests per
  /// minute.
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
