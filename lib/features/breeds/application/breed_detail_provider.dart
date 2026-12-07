import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breed_detail_provider.g.dart';

/// The status of the free plan's rate limit (`plans/api_reference.md` §6 sexies).
const int _rateLimitStatus = 429;

/// Automatic retries are off: a failure reaches the screen, and the user is the
/// one who tries again — through the `Reintentar` action, never automatically.
Duration? _noRetry(int retryCount, Object error) => null;

/// The breed behind `/breeds/:id`: seeded with whatever the list already has,
/// then refreshed from the endpoint.
///
/// The seed is **read**, not watched: it is the record the user tapped, and
/// following the list would run this read again every time a page lands. The
/// endpoint still answers — that is decision L1.4 (refresh and confirm), not a
/// data need: a search result is a complete record (`plans/api_reference.md`
/// §6 quater) and the seed reads the same items the search fills.
///
/// A failed read keeps the seeded breed, because it is exactly what the user
/// asked for when tapping the card; only an empty seed turns the failure into
/// the screen's error. A `429` opens the shared cooldown either way, so the
/// penalty also starts from this read and not only from the list.
///
/// Automatic retry is off for the same reason it is off in the list: Riverpod
/// would otherwise retry a `429` on its own, which is exactly what the free
/// plan's ten requests per minute cannot afford.
@Riverpod(retry: _noRetry)
Future<Breed> breedDetail(Ref ref, String id) async {
  final repository = ref.watch(breedsRepositoryProvider);
  final seeded = _seeded(ref.read(breedsNotifierProvider).value, id);
  try {
    return await repository.getById(id);
  } on AppException catch (error) {
    if (error is ServerException && error.statusCode == _rateLimitStatus) {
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
