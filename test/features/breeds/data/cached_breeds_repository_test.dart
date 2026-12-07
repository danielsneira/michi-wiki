import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/cached_breeds_repository.dart';

import '../../../fakes/fake_breeds_repository.dart';

const _a = Breed(
  id: 'a',
  name: 'A',
  description: 'd',
  temperament: 't',
  lifeSpan: '1',
);
const _b = Breed(
  id: 'b',
  name: 'B',
  description: 'd',
  temperament: 't',
  lifeSpan: '2',
);

/// The cached decorator under test, over a fake the test also drives.
void main() {
  late DateTime now;
  late FakeBreedsRepository inner;
  late CachedBreedsRepository repository;

  setUp(() {
    now = DateTime.utc(2026, 12, 7, 12);
    inner = FakeBreedsRepository(breeds: [_a, _b]);
    repository = CachedBreedsRepository(
      inner,
      clock: () => now,
      ttl: const Duration(hours: 1),
    );
  });

  Future<void> advanceTo(Duration elapsed) async => now = now.add(elapsed);

  test('a page inside the window is served from memory', () async {
    await repository.getPage(page: 0, limit: 25);
    final second = await repository.getPage(page: 0, limit: 25);

    expect(second.items, [_a, _b]);
    expect(inner.pageCalls, 1, reason: 'the second read never left');
  });

  test('a page is refetched exactly when the TTL expires', () async {
    await repository.getPage(page: 0, limit: 25);

    await advanceTo(const Duration(minutes: 59, seconds: 59));
    await repository.getPage(page: 0, limit: 25);
    expect(inner.pageCalls, 1, reason: '59:59 is still inside the hour');

    await advanceTo(const Duration(seconds: 1));
    await repository.getPage(page: 0, limit: 25);
    expect(inner.pageCalls, 2, reason: 'at 60:00 the entry is expired');
  });

  test('an expired entry is replaced by the fresh answer', () async {
    await repository.getPage(page: 0, limit: 25);

    inner.breeds = [_b];
    await advanceTo(const Duration(hours: 1));

    final page = await repository.getPage(page: 0, limit: 25);

    expect(page.items, [_b], reason: 'the stale page must not be served');
  });

  test('every page and limit pair is its own key', () async {
    await repository.getPage(page: 0, limit: 25);
    await repository.getPage(page: 1, limit: 25);
    await repository.getPage(page: 0, limit: 50);

    expect(inner.pageCalls, 3);

    await repository.getPage(page: 0, limit: 25);
    expect(inner.pageCalls, 3, reason: 'the first key is still cached');
  });

  test('a detail is cached by id', () async {
    final first = await repository.getById('a');
    final second = await repository.getById('a');

    expect(first, _a);
    expect(second, _a);
    expect(inner.byIdCalls, 1);
  });

  test('two ids are two keys', () async {
    await repository.getById('a');
    await repository.getById('b');

    expect(inner.byIdCalls, 2);
  });

  test('a failed page is never cached', () async {
    inner.error = const NetworkException();
    await expectLater(
      repository.getPage(page: 0, limit: 25),
      throwsA(isA<NetworkException>()),
    );

    inner.error = null;
    final page = await repository.getPage(page: 0, limit: 25);

    expect(page.items, [_a, _b]);
    expect(inner.pageCalls, 2, reason: 'the retry really left for the network');
  });

  test('a failed detail is never cached', () async {
    inner.error = const ServerException(ApiConstants.rateLimitStatus);
    await expectLater(repository.getById('a'), throwsA(isA<ServerException>()));

    inner.error = null;
    expect(await repository.getById('a'), _a);
    expect(inner.byIdCalls, 2);
  });

  test('a search is never cached', () async {
    await repository.search(query: 'siam', page: 0, limit: 25);
    await repository.search(query: 'siam', page: 0, limit: 25);

    expect(
      inner.searchCalls,
      2,
      reason: 'a map keyed by free text would grow without a ceiling',
    );
    expect(inner.pageCalls, 0);
  });

  test('clearCache drops every page and detail', () async {
    await repository.getPage(page: 0, limit: 25);
    await repository.getById('a');

    repository.clearCache();

    await repository.getPage(page: 0, limit: 25);
    await repository.getById('a');

    expect(inner.pageCalls, 2);
    expect(inner.byIdCalls, 2);
  });
}
