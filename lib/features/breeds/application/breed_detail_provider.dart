import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'breed_detail_provider.g.dart';

/// Automatic retries are off: a failure reaches the screen, and the user is the
/// one who tries again — through the `Reintentar` action, never automatically.
Duration? _noRetry(int retryCount, Object error) => null;

/// The breed behind `/breeds/:id`, read from the endpoint.
///
/// It is the confirmation the screen shows on top of the record the list already
/// loaded, and nothing else: the seed is a **screen** decision, because the seed
/// is a record the list holds and this provider only knows the endpoint. That is
/// why a failure is never swallowed here — it resolves as an error, which is how
/// the screen learns that the refresh it asked for did not land.
///
/// A `429` opens the shared cooldown before leaving: the penalty belongs to the
/// read that spent the request. Automatic retry is off for the same reason as in
/// the list, since Riverpod would retry a `429` the free plan cannot afford.
@Riverpod(retry: _noRetry)
Future<Breed> breedDetail(Ref ref, String id) async {
  final repository = ref.watch(breedsRepositoryProvider);
  try {
    return await repository.getById(id);
  } on AppException catch (error) {
    if (error is ServerException &&
        error.statusCode == ApiConstants.rateLimitStatus) {
      ref.read(rateLimitCooldownProvider.notifier).start();
    }
    rethrow;
  }
}
