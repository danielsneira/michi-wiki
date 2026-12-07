import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/breed_detail_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';

const Breed _abyssinian = Breed(
  id: 'abys',
  name: 'Abyssinian',
  description: 'The list record.',
  temperament: 'Active',
  lifeSpan: '14-17',
);

const Breed _bengal = Breed(
  id: 'beng',
  name: 'Bengal',
  description: 'A spotted cat.',
  temperament: 'Energetic',
  lifeSpan: '12-16',
);

/// Serves the catalog and fails only the detail read while [detailError] is set:
/// the list and the detail fail for different reasons, and this is the layer
/// that has to tell them apart.
final class _DetailFailingRepository extends BreedsRepositoryStub {
  _DetailFailingRepository(this.breeds);

  final List<Breed> breeds;
  AppException? detailError;
  int pageCalls = 0;
  int byIdCalls = 0;

  @override
  List<Breed> get servedBreeds => breeds;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    return pageOf(breeds, page: page, limit: limit);
  }

  @override
  Future<Breed> getById(String id) async {
    byIdCalls++;
    final failure = detailError;
    if (failure != null) throw failure;
    for (final breed in breeds) {
      if (breed.id == id) return breed;
    }
    throw const ServerException(404);
  }
}

ProviderContainer _container(_DetailFailingRepository repository) {
  final container = ProviderContainer(
    overrides: [breedsRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

/// Loads the list the way the landing does, so the seed is available.
Future<void> _loadList(ProviderContainer container) async {
  final subscription = container.listen(breedsNotifierProvider, (_, _) {});
  addTearDown(subscription.close);
  await container.read(breedsNotifierProvider.future);
}

/// Reads the detail the way the screen does: watched, so the family does not
/// dispose itself while the read is in flight.
Future<Breed> _detail(ProviderContainer container, String id) {
  final provider = breedDetailProvider(id);
  final subscription = container.listen(provider, (_, _) {});
  addTearDown(subscription.close);
  return container.read(provider.future);
}

void main() {
  test('answers with the endpoint record after a single detail read', () async {
    final repository = _DetailFailingRepository([_abyssinian, _bengal]);
    final container = _container(repository);
    await _loadList(container);

    final breed = await _detail(container, 'abys');

    expect(breed, _abyssinian);
    expect(repository.byIdCalls, 1);
    expect(
      repository.pageCalls,
      1,
      reason: 'seeding from the list costs no second page request',
    );
  });

  test('a failed read leaves as an error instead of a silent seed', () async {
    final repository = _DetailFailingRepository([_abyssinian, _bengal]);
    final container = _container(repository);
    await _loadList(container);
    repository.detailError = const NetworkException();

    // Seeding is a screen decision: the provider reports what the endpoint
    // answered, so the failure is visible instead of swallowed.
    await expectLater(
      _detail(container, 'abys'),
      throwsA(isA<NetworkException>()),
    );
    expect(repository.byIdCalls, 1);
  });

  test('an id that is nowhere is a 404', () async {
    final repository = _DetailFailingRepository([_abyssinian]);
    final container = _container(repository);
    await _loadList(container);

    await expectLater(
      _detail(container, 'nope'),
      throwsA(
        isA<ServerException>().having(
          (error) => error.statusCode,
          'statusCode',
          404,
        ),
      ),
    );
  });

  test(
    'a 429 on the detail opens the cooldown and reports the failure',
    () async {
      final repository = _DetailFailingRepository([_abyssinian]);
      final container = _container(repository);
      await _loadList(container);
      repository.detailError = const ServerException(
        ApiConstants.rateLimitStatus,
      );

      // The penalty that came with the failure is opened all the same: the next
      // tap is a request the free plan may not have.
      await expectLater(
        _detail(container, 'abys'),
        throwsA(isA<ServerException>()),
      );
      expect(
        container.read(rateLimitCooldownProvider),
        AppDurations.rateLimitCooldown.inSeconds,
      );
    },
  );

  test(
    'a 429 without a seed leaves as an error with the cooldown open',
    () async {
      final repository = _DetailFailingRepository([_abyssinian]);
      final container = _container(repository);
      await _loadList(container);
      repository.detailError = const ServerException(
        ApiConstants.rateLimitStatus,
      );

      await expectLater(
        _detail(container, 'nope'),
        throwsA(isA<ServerException>()),
      );
      expect(
        container.read(rateLimitCooldownProvider),
        AppDurations.rateLimitCooldown.inSeconds,
      );
    },
  );
}
