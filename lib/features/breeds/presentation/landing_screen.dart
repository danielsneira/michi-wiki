import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_empty_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_error_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

/// The landing: a fixed search header and the scrollable breed grid below it.
///
/// It watches [filteredBreedsProvider], so the search never issues a request:
/// every keystroke only refilters the list that is already in memory.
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
          children: [
            const LandingSearchField(),
            Expanded(
              child: breeds.when(
                // A retry must show the indicator again instead of the stale
                // error or list.
                skipLoadingOnRefresh: false,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => BreedsErrorState(error: error),
                data: (breeds) => breeds.isEmpty
                    ? BreedsEmptyState(query: query)
                    : BreedGrid(
                        breeds: breeds,
                        imageFactory: imageFactory,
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
