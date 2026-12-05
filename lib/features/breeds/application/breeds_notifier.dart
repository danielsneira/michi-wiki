import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';

/// The single load of the breed list. Retry is `ref.invalidate(...)`.
class BreedsNotifier extends AsyncNotifier<List<Breed>> {
  @override
  Future<List<Breed>> build() =>
      ref.watch(breedsRepositoryProvider).fetchBreeds();
}

/// Automatic retries are off: a failure must reach the UI as `AsyncError`
/// (and a 429 must not be hammered); retry is manual via `invalidate`.
final breedsNotifierProvider =
    AsyncNotifierProvider<BreedsNotifier, List<Breed>>(
      BreedsNotifier.new,
      retry: (_, _) => null,
    );
