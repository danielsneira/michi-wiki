import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_empty_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_error_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The landing: a fixed search header and the scrollable breed grid below it.
///
/// It watches [filteredBreedsProvider], so the search never issues a request:
/// every keystroke only refilters the list that is already in memory. The
/// search field, the busy indicator and the pull to refresh affordance come
/// from `adaptive.dart`; both platform branches read the same providers.
class LandingScreen extends ConsumerWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breeds = ref.watch(filteredBreedsProvider);
    final imageFactory = ref.watch(networkImageFactoryProvider);
    final query = _effectiveQuery(ref);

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
                error: (error, stackTrace) => BreedsErrorState(error: error),
                data: (breeds) => breeds.isEmpty
                    ? BreedsEmptyState(query: query)
                    : BreedGrid(
                        breeds: breeds,
                        imageFactory: imageFactory,
                        onRefresh: () => _refresh(ref),
                        onOpen: (breed) => _openDetail(context, breed),
                        onMore: (breed) => _openDetail(context, breed),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The pull gesture: the same action on both platform branches. The gesture
  /// waits for the reload, and a failure is rendered by the error state instead
  /// of escaping from the refresh callback.
  ///
  /// A pull that lands while a request is already in flight is ignored: the
  /// free plan answers `429` after 10 requests per minute, so the gesture must
  /// never spend a second one.
  Future<void> _refresh(WidgetRef ref) async {
    if (ref.read(breedsNotifierProvider).isLoading) return;
    ref.invalidate(breedsNotifierProvider);
    await ref
        .read(breedsNotifierProvider.future)
        .catchError((Object error) => const <Breed>[]);
  }

  /// The text the empty state quotes: the debounced query is the one
  /// [filteredBreedsProvider] actually filtered with.
  static String _effectiveQuery(WidgetRef ref) {
    final debounced = ref.watch(breedsSearchDebouncedProvider).value;
    final raw = ref.watch(breedsSearchQueryProvider);
    return (debounced ?? raw).trim();
  }

  static void _openDetail(BuildContext context, Breed breed) {
    unawaited(context.push(AppRoutes.breedDetail(breed.id)));
  }
}
