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

class LandingScreen extends ConsumerWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breeds = ref.watch(breedsNotifierProvider);
    final imageFactory = ref.watch(networkImageFactoryProvider);
    // A load in flight owns the frame and hides the previous notice.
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
                // A retry must show the skeleton again, not the stale error or list.
                skipLoadingOnRefresh: false,
                loading: () => _grid(
                  context,
                  ref,
                  imageFactory,
                  breeds: const [],
                  hasMore: true,
                  isLoadingMore: true,
                ),
                // Keeping the items would show a list that does not answer the query.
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
