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
/// It is only the confirmation shown on top of the record the list already loaded:
/// the seed is a **screen** decision, so a failure is never swallowed here — it
/// resolves as an error, which is how the screen learns the refresh did not land.
///
/// A `429` opens the shared cooldown before leaving, and automatic retry is off
/// because Riverpod would retry a status the free plan cannot afford.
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
