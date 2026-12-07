import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/network/breeds_api.dart';
import 'package:michi_wiki/features/breeds/application/breed_detail_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/data/remote_breeds_repository.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';

/// The window the search waits for, plus a millisecond: the point where the
/// debounced stream has emitted and the state machine may or may not spend a
/// request on the same query it already had.
final Duration _afterDebounce =
    AppDurations.searchDebounce + const Duration(milliseconds: 1);

/// One breed, in the payload shape the API returns.
const String _oneBreedPayload =
    '[{"id":"abys","name":"Abyssinian","description":"d","temperament":"t",'
    '"life_span":"14-17","origin":"Egypt"}]';

Breed _breed(int index, {String description = 'from the list'}) => Breed(
  id: 'breed-$index',
  name: 'Breed $index',
  description: description,
  temperament: 'Temperament $index',
  lifeSpan: '12-15',
);

List<Breed> _breeds(int count) => [
  for (var index = 1; index <= count; index++) _breed(index),
];

/// The applied query the state machine is built for, fixed by the test.
///
/// Overriding the notifier — instead of typing and waiting — is what keeps these
/// cases about the contract of the request and not about the debounce.
final class _FixedAppliedQuery extends BreedsAppliedQuery {
  _FixedAppliedQuery(this.value);

  final String value;

  @override
  String build() => value;
}

ProviderContainer _container(
  IBreedsRepository repository, {
  String? appliedQuery,
}) {
  final container = ProviderContainer(
    overrides: [
      breedsRepositoryProvider.overrideWithValue(repository),
      if (appliedQuery != null)
        breedsAppliedQueryProvider.overrideWith(
          () => _FixedAppliedQuery(appliedQuery),
        ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Reads the state the way the screen does, keeping the notifier listened to.
Future<BreedsState> _start(ProviderContainer container) {
  final subscription = container.listen(breedsNotifierProvider, (_, _) {});
  addTearDown(subscription.close);
  return container.read(breedsNotifierProvider.future);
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
  testWidgets('the start spends one page 0 request past the debounce window', (
    tester,
  ) async {
    final repository = PagedBreedsRepository(_breeds(30));
    final container = _container(repository);
    final subscription = container.listen(breedsNotifierProvider, (_, _) {});
    addTearDown(subscription.close);

    await tester.pump();
    // The untouched field emits `''` when the window closes. Applying the query
    // the state was already built for must not rebuild it: a second read would
    // cost one of the ten requests the free plan allows per minute.
    await tester.pump(_afterDebounce);
    await tester.pump();

    expect(repository.pageRequests, [
      (page: 0, limit: ApiConstants.breedsPageSize),
    ]);
    expect(repository.searchRequests, isEmpty);
  });

  test(
    'a query with reserved characters reaches the endpoint intact',
    () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(_oneBreedPayload, 200);
      });
      final repository = RemoteBreedsRepository(
        BreedsApi(client, apiKey: 'test-key'),
      );
      final container = _container(repository, appliedQuery: 'a b&c#d');

      await _start(container);

      expect(captured.method, 'GET');
      expect(captured.url.path, '/v1/breeds/search');
      expect(captured.url.queryParameters, {
        'q': 'a b&c#d',
        'limit': '${ApiConstants.breedsPageSize}',
        'page': '0',
      });
      expect(
        captured.url.query.split('&'),
        hasLength(3),
        reason: 'the reserved characters are encoded, not used as separators',
      );
    },
  );

  test('25 items of 25 close hasMore; 26 open it', () async {
    for (final (count, expected) in [(25, false), (26, true)]) {
      final container = _container(PagedBreedsRepository(_breeds(count)));

      final state = await _start(container);

      expect(
        state.hasMore,
        expected,
        reason: 'the server counted $count and the page carried 25',
      );
    }
  });

  test('the search paginates through the same loadMore', () async {
    final repository = PagedBreedsRepository(
      _breeds(30),
      searchResults: _breeds(30),
    );
    final container = _container(repository, appliedQuery: 'breed');

    final first = await _start(container);
    expect(first.items, hasLength(ApiConstants.breedsPageSize));
    expect(first.hasMore, isTrue);

    await container.read(breedsNotifierProvider.notifier).loadMore();

    final after = container.read(breedsNotifierProvider).requireValue;
    expect(repository.searchRequests.map((request) => request.page), [0, 1]);
    expect(
      repository.pageRequests,
      isEmpty,
      reason: 'a search never falls back to the catalog endpoint',
    );
    expect(after.items, hasLength(30));
    expect(
      after.hasMore,
      isFalse,
      reason: 'the second page came back short, which is the search end',
    );
  });

  test('the endpoint record wins over the list seed', () async {
    const seed = Breed(
      id: 'abys',
      name: 'Abyssinian',
      description: 'from the list',
      temperament: 'Active',
      lifeSpan: '14-17',
    );
    const endpoint = Breed(
      id: 'abys',
      name: 'Abyssinian',
      description: 'from the endpoint',
      temperament: 'Active',
      lifeSpan: '14-17',
    );
    final repository = PagedBreedsRepository(
      [seed],
      byIdAnswers: {'abys': endpoint},
    );
    final container = _container(repository);
    await _start(container);

    final breed = await _detail(container, 'abys');

    expect(breed.description, 'from the endpoint');
    expect(
      repository.byIdCalls,
      1,
      reason: 'the seed is a first paint, not a replacement for the read',
    );
  });

  test('a 404 with a seed present is still a 404 for the provider', () async {
    const seed = Breed(
      id: 'abys',
      name: 'Abyssinian',
      description: 'from the list',
      temperament: 'Active',
      lifeSpan: '14-17',
    );
    final repository = PagedBreedsRepository([
      seed,
    ], byIdError: const ServerException(404));
    final container = _container(repository);
    await _start(container);

    // The read reports what the endpoint answered; the screen decides that a
    // breed which no longer exists keeps the record it already had.
    await expectLater(
      _detail(container, 'abys'),
      throwsA(
        isA<ServerException>().having(
          (error) => error.statusCode,
          'statusCode',
          404,
        ),
      ),
    );
    expect(repository.byIdCalls, 1);
  });
}
