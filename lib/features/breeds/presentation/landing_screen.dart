import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_empty_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_error_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The landing: a fixed search header and the scrollable breed grid below it.
///
/// It renders the single state of [breedsNotifierProvider]: the list and the
/// search are one state machine, so nothing here filters in memory and nothing
/// here knows a `page` or a `limit`. Typing writes the raw query; the request
/// leaves once [AppDurations.searchDebounce] stabilizes it. The search field,
/// the busy indicator and the pull to refresh affordance come from
/// `adaptive.dart`; both platform branches read the same providers.
///
/// Pagination is manual in this PR: PR-19 wires `loadMore()` to the scroll.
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
                // A retry must show the indicator again instead of the stale
                // error or list.
                skipLoadingOnRefresh: false,
                loading: () => const Center(child: AppLoadingIndicator()),
                error: (error, stackTrace) {
                  // A failed next page keeps the items it already had: only a
                  // failure with nothing to show takes the screen over.
                  final state = breeds.value;
                  if (state != null && state.items.isNotEmpty) {
                    return _grid(context, ref, state, imageFactory);
                  }
                  return BreedsErrorState(error: error);
                },
                data: (state) => state.items.isEmpty
                    ? BreedsEmptyState(query: state.query)
                    : _grid(context, ref, state, imageFactory),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The grid, wired to the two actions the state machine owns.
  ///
  /// The pull gesture waits for the reload, which clears the cache and reads
  /// page `0` again; a gesture that lands while a request is in flight is
  /// ignored inside `refresh()`, because the free plan answers `429` after ten
  /// requests per minute.
  Widget _grid(
    BuildContext context,
    WidgetRef ref,
    BreedsState state,
    NetworkImageFactory imageFactory,
  ) {
    // PR-19: the scroll trigger that calls `loadMore()` lands in this grid.
    return BreedGrid(
      breeds: state.items,
      imageFactory: imageFactory,
      onRefresh: () => ref.read(breedsNotifierProvider.notifier).refresh(),
      onOpen: (breed) => _openDetail(context, breed),
      onMore: (breed) => _openDetail(context, breed),
    );
  }

  static void _openDetail(BuildContext context, Breed breed) {
    unawaited(context.push(AppRoutes.breedDetail(breed.id)));
  }
}
