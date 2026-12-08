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

Breed _breed(int index) => Breed(
  id: 'breed-$index',
  name: 'Breed $index',
  description: 'Description $index',
  temperament: 'Temperament $index',
  lifeSpan: '12-15',
  origin: 'Egypt',
);

List<Breed> _breeds(int count) => [
  for (var index = 1; index <= count; index++) _breed(index),
];

/// Answers page `0` at once and keeps every later page in flight, which is the
/// only way to observe a second `loadMore()` landing on a page already loading.
final class _SlowNextPageRepository extends BreedsRepositoryStub {
  _SlowNextPageRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<BreedsPage> pending = Completer<BreedsPage>();
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    pageCalls++;
    if (page > 0) return pending.future;
    return Future<BreedsPage>.syncValue(_page(0, limit));
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) => getPage(page: page, limit: limit);

  BreedsPage _page(int page, int limit) {
    final start = page * limit;
    return BreedsPage(
      items: start >= breeds.length
          ? const <Breed>[]
          : breeds.sublist(start, (start + limit).clamp(0, breeds.length)),
      page: page,
      limit: limit,
      totalCount: breeds.length,
    );
  }
}

/// Never answers: the first load stays in flight.
final class _PendingFirstPageRepository extends BreedsRepositoryStub {
  _PendingFirstPageRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<BreedsPage> completer = Completer<BreedsPage>();
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    pageCalls++;
    return completer.future;
  }
}

/// Answers the first page `0` read at once and keeps every later read in
/// [pending]: the shape of a refresh stranded while the applied query changes.
final class _SlowRefreshRepository extends BreedsRepositoryStub {
  _SlowRefreshRepository(this.breeds, {this.searchResults});

  final List<Breed> breeds;
  final List<Breed>? searchResults;
  final Completer<BreedsPage> pending = Completer<BreedsPage>();
  int pageCalls = 0;
  int searchCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    pageCalls++;
    if (pageCalls > 1) return pending.future;
    return Future<BreedsPage>.syncValue(
      _page(breeds, page: page, limit: limit),
    );
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    searchCalls++;
    return _page(searchResults ?? breeds, page: page, limit: limit);
  }

  BreedsPage _page(List<Breed> all, {required int page, required int limit}) {
    final start = page * limit;
    return BreedsPage(
      items: start >= all.length
          ? const <Breed>[]
          : all.sublist(start, (start + limit).clamp(0, all.length)),
      page: page,
      limit: limit,
      totalCount: all.length,
    );
  }
}

/// The applied query, switchable by the test: changing it rebuilds the state
/// machine without waiting for the debounce.
final class _SwitchableAppliedQuery extends BreedsAppliedQuery {
  @override
  String build() => '';

  String get query => state;

  set query(String value) => state = value;
}

/// Paginates but reports no `pagination-count`, the shape `/breeds` would have
/// if the header ever stopped arriving.
final class _CountlessRepository extends BreedsRepositoryStub {
  _CountlessRepository(this.breeds);

  final List<Breed> breeds;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    final start = page * limit;
    return BreedsPage(
      items: start >= breeds.length
          ? const <Breed>[]
          : breeds.sublist(start, (start + limit).clamp(0, breeds.length)),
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

/// Reads the state the way the screen does, keeping the notifier listened to.
Future<BreedsState> _start(ProviderContainer container) {
  final subscription = container.listen(breedsNotifierProvider, (_, _) {});
  addTearDown(subscription.close);
  return container.read(breedsNotifierProvider.future);
}

void main() {
  group('first load', () {
    test('spends exactly one request, for page 0 with the page size', () async {
      final repository = PagedBreedsRepository(_breeds(30));

      final state = await _start(_container(repository));

      expect(repository.pageRequests, [
        (page: 0, limit: ApiConstants.breedsPageSize),
      ]);
      expect(repository.searchRequests, isEmpty);
      expect(state.items, _breeds(25));
      expect(state.page, 0);
      expect(state.query, '');
      expect(state.isLoadingMore, isFalse);
      expect(
        state.hasMore,
        isTrue,
        reason: '25 items of the 30 the server counted',
      );
    });

    test('a failure stays as AsyncError with no automatic retry', () async {
      final repository = PagedBreedsRepository(
        _breeds(30),
        error: const NetworkException(),
      );
      final container = _container(repository);
      final subscription = container.listen(breedsNotifierProvider, (_, _) {});
      addTearDown(subscription.close);

      await expectLater(
        container.read(breedsNotifierProvider.future),
        throwsA(isA<NetworkException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(container.read(breedsNotifierProvider).hasError, isTrue);
      expect(
        repository.pageRequests,
        hasLength(1),
        reason: 'a 429 or a drop costs exactly one request',
      );
    });
  });

  group('loadMore', () {
    test('appends the next page in order and walks the page', () async {
      final repository = PagedBreedsRepository(_breeds(30));
      final container = _container(repository);
      await _start(container);

      await container.read(breedsNotifierProvider.notifier).loadMore();

      final state = container.read(breedsNotifierProvider).requireValue;
      expect(state.items, _breeds(30));
      expect(state.page, 1);
      expect(state.isLoadingMore, isFalse);
      expect(state.hasMore, isFalse, reason: '30 of 30 items are on screen');
      expect(repository.pageRequests, [
        (page: 0, limit: ApiConstants.breedsPageSize),
        (page: 1, limit: ApiConstants.breedsPageSize),
      ]);
    });

    test('two calls during the page in flight spend one request', () async {
      final repository = _SlowNextPageRepository(_breeds(30));
      final container = _container(repository);
      await _start(container);
      final notifier = container.read(breedsNotifierProvider.notifier);

      final first = notifier.loadMore();
      final second = notifier.loadMore();

      expect(
        repository.pageCalls,
        2,
        reason: 'the first page plus the single page in flight',
      );
      expect(
        container.read(breedsNotifierProvider).requireValue.isLoadingMore,
        isTrue,
      );

      repository.pending.complete(
        repository._page(1, ApiConstants.breedsPageSize),
      );
      await Future.wait([first, second]);

      expect(repository.pageCalls, 2);
      expect(
        container.read(breedsNotifierProvider).requireValue.items,
        _breeds(30),
      );
    });

    test('does nothing when hasMore is false', () async {
      final repository = PagedBreedsRepository(_breeds(7));
      final container = _container(repository);
      final first = await _start(container);
      expect(first.hasMore, isFalse, reason: '7 of 7 items came back');

      await container.read(breedsNotifierProvider.notifier).loadMore();

      expect(repository.pageRequests, hasLength(1));
      expect(
        container.read(breedsNotifierProvider).requireValue.items,
        _breeds(7),
      );
    });

    test(
      'a failed page keeps the items and exposes the error in the state',
      () async {
        final repository = PagedBreedsRepository(_breeds(30));
        final container = _container(repository);
        await _start(container);
        repository.error = const NetworkException();

        await container.read(breedsNotifierProvider.notifier).loadMore();

        final state = container.read(breedsNotifierProvider);
        expect(
          state.hasError,
          isFalse,
          reason: 'an `AsyncError` would replace the items still on screen',
        );
        expect(state.requireValue.loadMoreError, isA<NetworkException>());
        expect(
          state.value?.items,
          _breeds(25),
          reason: 'a failed next page never empties the list',
        );
        expect(state.value?.isLoadingMore, isFalse);
        expect(state.value?.page, 0, reason: 'the page did not advance');
        expect(
          state.value?.hasMore,
          isFalse,
          reason: 'the scroll trigger must not retry the failed page',
        );
      },
    );

    test('a 429 on the next page opens the cooldown', () async {
      final repository = PagedBreedsRepository(_breeds(30));
      final container = _container(repository);
      await _start(container);
      repository.error = const ServerException(ApiConstants.rateLimitStatus);

      await container.read(breedsNotifierProvider.notifier).loadMore();

      expect(container.read(breedsNotifierProvider).value?.items, _breeds(25));
      expect(
        container.read(rateLimitCooldownProvider),
        AppDurations.rateLimitCooldown.inSeconds,
        reason: 'the penalty starts from the read, not only from the widget',
      );
    });
  });

  group('hasMore', () {
    test(
      'compares against the count, never the reported pagination-limit',
      () async {
        final small = PagedBreedsRepository(_breeds(30), reportedLimit: 5);
        final smallState = await _start(_container(small));
        expect(
          smallState.hasMore,
          isTrue,
          reason: '25 items of 30, even when pagination-limit says 5',
        );

        final large = PagedBreedsRepository(_breeds(60), reportedLimit: 100);
        final largeState = await _start(_container(large));
        expect(
          largeState.hasMore,
          isTrue,
          reason: '25 items of 60, even when pagination-limit says 100',
        );
      },
    );

    test('a response without a count falls back to a full page', () async {
      // `pagination-count` absent: the end of the list is a short page, never a
      // guess of 107.
      final repository = _CountlessRepository(_breeds(30));
      final container = _container(repository);
      final first = await _start(container);
      expect(first.hasMore, isTrue, reason: 'a full page: 25 items came back');

      await container.read(breedsNotifierProvider.notifier).loadMore();

      final state = container.read(breedsNotifierProvider).requireValue;
      expect(state.items, _breeds(30));
      expect(state.hasMore, isFalse, reason: '5 items is a short page');
    });
  });

  group('refresh', () {
    test('drops the cache and reads page 0 again', () async {
      final inner = PagedBreedsRepository(_breeds(30));
      final repository = CachedBreedsRepository(
        inner,
        clock: () => DateTime.utc(2026, 12, 7),
        ttl: ApiConstants.breedsCacheTtl,
      );
      final container = _container(repository);
      final notifier = container.read(breedsNotifierProvider.notifier);
      await _start(container);
      await notifier.loadMore();
      expect(
        container.read(breedsNotifierProvider).requireValue.page,
        1,
        reason: 'two pages are on screen before the gesture',
      );
      expect(inner.pageRequests, hasLength(2));

      await notifier.refresh();

      expect(
        inner.pageRequests,
        hasLength(3),
        reason: 'a warm cache would make the gesture a silent no-op',
      );
      final state = container.read(breedsNotifierProvider).requireValue;
      expect(state.page, 0, reason: 'a refresh starts over at the first page');
      expect(
        state.items,
        _breeds(25),
        reason: 'the accumulated pages are dropped, not appended to',
      );
    });

    test('a refresh during the first load spends no second request', () async {
      final repository = _PendingFirstPageRepository(_breeds(30));
      final container = _container(repository);
      final subscription = container.listen(breedsNotifierProvider, (_, _) {});
      addTearDown(subscription.close);

      unawaited(container.read(breedsNotifierProvider.future));
      await container.read(breedsNotifierProvider.notifier).refresh();
      expect(repository.pageCalls, 1);

      repository.completer.complete(
        BreedsPage(
          items: _breeds(25),
          page: 0,
          limit: ApiConstants.breedsPageSize,
          totalCount: 30,
        ),
      );
      await container.read(breedsNotifierProvider.future);
      expect(repository.pageCalls, 1);
    });
  });

  group('refresh races', () {
    test('a next page that lands after a refresh is discarded', () async {
      final repository = _SlowNextPageRepository(_breeds(30));
      final container = _container(repository);
      await _start(container);
      final notifier = container.read(breedsNotifierProvider.notifier);

      final inFlight = notifier.loadMore();
      await notifier.refresh();

      repository.pending.complete(
        repository._page(1, ApiConstants.breedsPageSize),
      );
      await inFlight;

      final state = container.read(breedsNotifierProvider).requireValue;
      expect(
        state.items,
        _breeds(25),
        reason: 'a page read for the list the gesture restarted cannot land',
      );
      expect(state.page, 0);
      expect(state.isLoadingMore, isFalse);
      expect(
        state.hasMore,
        isTrue,
        reason: 'page 1 is still unread, so the scroll can read it',
      );

      // Nothing is skipped: the scroll reads page 1 again on its own.
      await notifier.loadMore();
      final reloaded = container.read(breedsNotifierProvider).requireValue;
      expect(repository.pageCalls, 3);
      expect(reloaded.items, _breeds(30));
      expect(reloaded.page, 1);
    });

    test(
      'a refresh while a next page is in flight spends no request',
      () async {
        final repository = _SlowNextPageRepository(_breeds(30));
        final container = _container(repository);
        await _start(container);
        final notifier = container.read(breedsNotifierProvider.notifier);

        final inFlight = notifier.loadMore();
        await notifier.refresh();

        expect(
          repository.pageCalls,
          2,
          reason: 'page 0 plus the one page already in flight',
        );

        // A scroll during the gesture cannot re-read the page it dropped: the
        // request would be thrown away, and the plan allows ten per minute.
        final scroll = notifier.loadMore();
        expect(repository.pageCalls, 2);

        repository.pending.complete(
          repository._page(1, ApiConstants.breedsPageSize),
        );
        await Future.wait([inFlight, scroll]);

        final state = container.read(breedsNotifierProvider).requireValue;
        expect(state.items, _breeds(25));
        expect(state.isLoadingMore, isFalse);
      },
    );

    test('a failed next page after a refresh does not surface', () async {
      final repository = _SlowNextPageRepository(_breeds(30));
      final container = _container(repository);
      await _start(container);
      final notifier = container.read(breedsNotifierProvider.notifier);

      final inFlight = notifier.loadMore();
      await notifier.refresh();
      repository.pending.completeError(const NetworkException());
      await inFlight;

      final state = container.read(breedsNotifierProvider);
      expect(
        state.hasError,
        isFalse,
        reason: 'the failure belongs to a page the gesture replaced',
      );
      expect(state.requireValue.loadMoreError, isNull);
      expect(state.requireValue.items, _breeds(25));
      expect(state.requireValue.page, 0);
    });

    test('a refresh that lands after the query changed is discarded', () async {
      final repository = _SlowRefreshRepository(
        _breeds(30),
        searchResults: [_breed(99)],
      );
      final appliedQuery = _SwitchableAppliedQuery();
      final container = ProviderContainer(
        overrides: [
          breedsRepositoryProvider.overrideWithValue(repository),
          breedsAppliedQueryProvider.overrideWith(() => appliedQuery),
        ],
      );
      addTearDown(container.dispose);
      await _start(container);
      final notifier = container.read(breedsNotifierProvider.notifier);

      final refreshing = notifier.refresh();
      appliedQuery.query = 'breed-99';
      final searched = await container.read(breedsNotifierProvider.future);
      expect(searched.query, 'breed-99');

      // The page read for the list the user left arrives late.
      repository.pending.complete(
        repository._page(
          _breeds(30),
          page: 0,
          limit: ApiConstants.breedsPageSize,
        ),
      );
      await refreshing;

      final state = container.read(breedsNotifierProvider).requireValue;
      expect(
        state.query,
        'breed-99',
        reason: 'the refresh belonged to the query the user left',
      );
      expect(state.items.map((breed) => breed.id), ['breed-99']);
    });
  });
}
