import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/cached_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';

Breed _breed(String name) => Breed(
  id: name.toLowerCase(),
  name: name,
  description: 'd',
  temperament: 't',
  lifeSpan: '1',
);

Breed _numbered(int index) => _breed('Breed $index');

final List<Breed> _catalog = [
  _breed('Persian'),
  _breed('Bengal'),
  _breed('Siamese'),
];

/// Answers page `0` of the list and the search at once, and keeps every later
/// list page in flight: the only way to have a page land after the query moved.
final class _SlowSecondPageRepository extends BreedsRepositoryStub {
  _SlowSecondPageRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<BreedsPage> pending = Completer<BreedsPage>();
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    pageCalls++;
    if (page > 0) return pending.future;
    return Future<BreedsPage>.syncValue(
      BreedsPage(
        items: breeds.take(limit).toList(),
        page: 0,
        limit: limit,
        totalCount: breeds.length + 5,
      ),
    );
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    final needle = query.toLowerCase();
    return BreedsPage(
      items: [
        for (final breed in breeds)
          if (breed.name.toLowerCase().contains(needle)) breed,
      ],
      page: page,
      limit: limit,
    );
  }
}

ProviderContainer _container(IBreedsRepository repository) {
  final container = ProviderContainer(
    overrides: [breedsRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

/// Mounts the state machine the way the screen does, keeping it listened to.
Future<BreedsState> _start(
  WidgetTester tester,
  ProviderContainer container,
) async {
  final subscription = container.listen(breedsNotifierProvider, (_, _) {});
  addTearDown(subscription.close);
  await tester.pump();
  return container.read(breedsNotifierProvider).requireValue;
}

/// Types [text] and waits out the debounce window. The window comes from the
/// token, never from a literal, so tuning the value does not break the suite.
Future<void> _type(
  WidgetTester tester,
  ProviderContainer container,
  String text,
) async {
  container.read(breedsSearchQueryProvider.notifier).set(text);
  await tester.pump(
    AppDurations.searchDebounce + const Duration(milliseconds: 1),
  );
  await tester.pump();
}

void main() {
  testWidgets('a stabilized query leaves once, with q and the page size', (
    tester,
  ) async {
    final repository = PagedBreedsRepository(_catalog);
    final container = _container(repository);
    await _start(tester, container);

    await _type(tester, container, 'beng');

    expect(repository.searchRequests, [
      (query: 'beng', page: 0, limit: ApiConstants.breedsPageSize),
    ]);
    expect(
      repository.pageRequests,
      hasLength(1),
      reason: 'typing never spends a page request',
    );
    final state = container.read(breedsNotifierProvider).requireValue;
    expect(state.items.map((breed) => breed.name), ['Bengal']);
    expect(state.query, 'beng');
  });

  testWidgets('nothing leaves before the window closes', (tester) async {
    final repository = PagedBreedsRepository(_catalog);
    final container = _container(repository);
    await _start(tester, container);

    container.read(breedsSearchQueryProvider.notifier).set('beng');
    await tester.pump(
      AppDurations.searchDebounce - const Duration(milliseconds: 1),
    );
    expect(repository.searchRequests, isEmpty);

    await tester.pump(const Duration(milliseconds: 2));
    await tester.pump();
    expect(repository.searchRequests, hasLength(1));
  });

  testWidgets(
    'a burst inside the window spends one request, for the last text',
    (tester) async {
      final repository = PagedBreedsRepository(_catalog);
      final container = _container(repository);
      await _start(tester, container);

      for (final text in ['b', 'be', 'ben', 'beng']) {
        container.read(breedsSearchQueryProvider.notifier).set(text);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(
        AppDurations.searchDebounce + const Duration(milliseconds: 1),
      );
      await tester.pump();

      expect(repository.searchRequests, [
        (query: 'beng', page: 0, limit: ApiConstants.breedsPageSize),
      ]);
    },
  );

  testWidgets('a query that is empty after trimming never calls search', (
    tester,
  ) async {
    final inner = PagedBreedsRepository(_catalog);
    // The cache is what makes coming back from the search free: it is the
    // decorator the app itself reads.
    final repository = CachedBreedsRepository(
      inner,
      clock: () => DateTime.utc(2026, 12, 7),
      ttl: ApiConstants.breedsCacheTtl,
    );
    final container = _container(repository);
    await _start(tester, container);
    await _type(tester, container, 'beng');
    expect(inner.searchRequests, hasLength(1));

    await _type(tester, container, '   ');

    expect(
      inner.searchRequests,
      hasLength(1),
      reason:
          'a blank query is not a search: without q the endpoint answers 10 '
          'arbitrary breeds',
    );
    expect(
      inner.pageRequests,
      hasLength(1),
      reason: 'the list comes back from the 1 h cache, with no request',
    );
    final state = container.read(breedsNotifierProvider).requireValue;
    expect(state.query, '');
    expect(state.items, _catalog);
  });

  testWidgets(
    'a query longer than the endpoint accepts is cut to 30 characters',
    (tester) async {
      final repository = PagedBreedsRepository(_catalog);
      final container = _container(repository);
      await _start(tester, container);

      await _type(tester, container, 'a' * 31);

      expect(repository.searchRequests.single.query, 'a' * 30);
    },
  );

  group('query normalization', () {
    test('a query of exactly the maximum length is left alone', () {
      final query = 'a' * breedsSearchQueryMaxLength;

      expect(normalizeBreedsQuery(query), query);
    });

    test('cutting at the limit never leaves half a surrogate pair', () {
      // 29 ASCII characters plus one astral character, then one more: 31 code
      // points and 32 UTF-16 code units. Cutting by code units would keep the
      // high surrogate of the emoji alone, and a lone surrogate is not a
      // character the endpoint can match.
      final query = '${'a' * 29}😀b';

      final normalized = normalizeBreedsQuery(query);

      expect(normalized, '${'a' * 29}😀');
      expect(normalized.runes, hasLength(breedsSearchQueryMaxLength));
      expect(
        normalized.codeUnits.last,
        isNot(inInclusiveRange(0xD800, 0xDBFF)),
        reason: 'a high surrogate with no low surrogate after it is invalid',
      );
    });
  });

  testWidgets('the query is trimmed before it leaves', (tester) async {
    final repository = PagedBreedsRepository(_catalog);
    final container = _container(repository);
    await _start(tester, container);

    await _type(tester, container, '  beng  ');

    expect(repository.searchRequests.single.query, 'beng');
    expect(container.read(breedsNotifierProvider).requireValue.query, 'beng');
  });

  testWidgets('the state shows what the search answered, with no local filter', (
    tester,
  ) async {
    // A server that answers something the query does not contain: the app must
    // render it instead of filtering it out in memory.
    final repository = PagedBreedsRepository(
      _catalog,
      searchResults: [_breed('Abyssinian')],
      filterSearchResults: false,
    );
    final container = _container(repository);
    await _start(tester, container);

    await _type(tester, container, 'zzz');

    expect(
      container
          .read(breedsNotifierProvider)
          .requireValue
          .items
          .map((b) => b.id),
      ['abyssinian'],
    );
  });

  testWidgets('a full search page keeps hasMore, a short one closes it', (
    tester,
  ) async {
    final full = PagedBreedsRepository(
      _catalog,
      searchResults: [
        for (var index = 1; index <= 25; index++) _numbered(index),
      ],
      // A `pagination-limit` the server reports instead of the one requested:
      // `hasMore` must not be computed from it.
      reportedLimit: 10,
    );
    final fullContainer = _container(full);
    await _start(tester, fullContainer);
    await _type(tester, fullContainer, 'breed');

    expect(full.searchRequests.single.limit, ApiConstants.breedsPageSize);
    expect(
      fullContainer.read(breedsNotifierProvider).requireValue.hasMore,
      isTrue,
      reason: '25 items is a full page, whatever pagination-limit says',
    );

    final short = PagedBreedsRepository(
      _catalog,
      searchResults: [
        for (var index = 1; index <= 24; index++) _numbered(index),
      ],
      reportedLimit: 24,
    );
    final shortContainer = _container(short);
    await _start(tester, shortContainer);
    await _type(tester, shortContainer, 'breed');

    expect(
      shortContainer.read(breedsNotifierProvider).requireValue.hasMore,
      isFalse,
      reason: 'a short page is the end of a search, which sends no count',
    );
  });

  testWidgets('a page that lands after the query changed is dropped', (
    tester,
  ) async {
    final repository = _SlowSecondPageRepository(_catalog);
    final container = _container(repository);
    await _start(tester, container);

    final loadMore = container.read(breedsNotifierProvider.notifier).loadMore();
    await _type(tester, container, 'beng');
    expect(container.read(breedsNotifierProvider).requireValue.query, 'beng');

    // The page requested for the previous list arrives late.
    repository.pending.complete(
      BreedsPage(
        items: [_breed('Persian')],
        page: 1,
        limit: ApiConstants.breedsPageSize,
        totalCount: _catalog.length,
      ),
    );
    await loadMore;

    final state = container.read(breedsNotifierProvider).requireValue;
    expect(state.query, 'beng');
    expect(
      state.items.map((breed) => breed.name),
      ['Bengal'],
      reason: 'the late page belongs to the list the user left',
    );
    expect(state.page, 0, reason: 'the search page never advanced');
  });

  testWidgets('a 429 on a search opens the shared cooldown', (tester) async {
    final repository = PagedBreedsRepository(_catalog);
    final container = _container(repository);
    await _start(tester, container);
    expect(container.read(rateLimitCooldownProvider), 0);

    repository.error = const ServerException(ApiConstants.rateLimitStatus);
    await _type(tester, container, 'beng');

    expect(
      container.read(rateLimitCooldownProvider),
      AppDurations.rateLimitCooldown.inSeconds,
      reason: 'the penalty also starts from a search, not only from the list',
    );
    expect(container.read(breedsNotifierProvider).hasError, isTrue);
  });

  testWidgets('a failed search is an error, not an empty result', (
    tester,
  ) async {
    final repository = PagedBreedsRepository(_catalog);
    final container = _container(repository);
    await _start(tester, container);
    repository.error = const NetworkException();
    await _type(tester, container, 'beng');

    final state = container.read(breedsNotifierProvider);
    expect(
      state.hasError,
      isTrue,
      reason: 'zero results is a 200, not an error',
    );
    expect(state.error, isA<NetworkException>());
  });
}
