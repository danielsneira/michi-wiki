import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/remote_breeds_repository.dart';

import '../../../fakes/fake_breeds_api.dart';

const _a = Breed(
  id: 'a',
  name: 'A',
  description: 'd',
  temperament: 't',
  lifeSpan: '1',
  origin: 'Egypt',
);
const _b = Breed(
  id: 'b',
  name: 'B',
  description: 'd',
  temperament: 't',
  lifeSpan: '2',
);

void main() {
  group('delegation', () {
    test('getPage forwards page and limit untouched', () async {
      final api = FakeBreedsApi(breeds: [_a, _b]);

      final page = await RemoteBreedsRepository(
        api,
      ).getPage(page: 3, limit: 25);

      expect(api.lastPageRequest, (page: 3, limit: 25));
      expect(page.items, [_a, _b]);
      expect(api.pageCalls, 1);
      expect(api.searchCalls, 0);
      expect(api.byIdCalls, 0);
    });

    test('search forwards query, page and limit', () async {
      final api = FakeBreedsApi(breeds: [_b]);

      final page = await RemoteBreedsRepository(
        api,
      ).search(query: 'siam', page: 1, limit: 25);

      expect(api.lastSearchRequest, (query: 'siam', page: 1, limit: 25));
      expect(page.items, [_b]);
      expect(api.pageCalls, 0, reason: 'a search never asks for a page');
    });

    test('getById forwards the id', () async {
      final api = FakeBreedsApi(breeds: [_a, _b]);

      final breed = await RemoteBreedsRepository(api).getById('b');

      expect(api.lastId, 'b');
      expect(breed, _b);
    });
  });

  group('errors', () {
    const failure = NetworkException();

    test('getPage propagates the AppException without wrapping it', () async {
      final api = FakeBreedsApi(error: failure);
      await expectLater(
        RemoteBreedsRepository(api).getPage(page: 0, limit: 25),
        throwsA(same(failure)),
      );
    });

    test('search propagates the AppException without wrapping it', () async {
      final api = FakeBreedsApi(error: failure);
      await expectLater(
        RemoteBreedsRepository(api).search(query: 'ab', page: 0, limit: 25),
        throwsA(same(failure)),
      );
    });

    test('getById propagates the AppException without wrapping it', () async {
      const missing = ServerException(404);
      final api = FakeBreedsApi(error: missing);
      await expectLater(
        RemoteBreedsRepository(api).getById('nope'),
        throwsA(same(missing)),
      );
    });
  });
}
