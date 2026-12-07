import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breed_detail_provider.g.dart';

/// Automatic retries are off: a failure reaches the screen, and the user is the
/// one who tries again — through the `Reintentar` action, never automatically.
Duration? _noRetry(int retryCount, Object error) => null;

/// The breed behind `/breeds/:id`: seeded with whatever the list already has,
/// then refreshed from the endpoint.
///
/// The seed is **read**, not watched: it is the record the user tapped, and
/// following the list would run this read again every time a page lands. The
/// endpoint still answers because it confirms the record, not because the seed is
/// incomplete.
///
/// A failed read keeps the seeded breed — exactly what the user asked for — and
/// only an empty seed turns the failure into the screen's error. A `429` opens the
/// shared cooldown either way. Automatic retry is off for the same reason as in
/// the list: Riverpod would retry a `429` the free plan cannot afford.
@Riverpod(retry: _noRetry)
Future<Breed> breedDetail(Ref ref, String id) async {
  final repository = ref.watch(breedsRepositoryProvider);
  final seeded = _seeded(ref.read(breedsNotifierProvider).value, id);
  try {
    return await repository.getById(id);
  } on AppException catch (error) {
    if (error is ServerException &&
        error.statusCode == ApiConstants.rateLimitStatus) {
      ref.read(rateLimitCooldownProvider.notifier).start();
    }
    if (seeded != null) return seeded;
    rethrow;
  }
}

/// The breed [id] in the loaded list, or `null` when it is not there yet.
Breed? _seeded(BreedsState? state, String id) {
  for (final breed in state?.items ?? const <Breed>[]) {
    if (breed.id == id) return breed;
  }
  return null;
}
