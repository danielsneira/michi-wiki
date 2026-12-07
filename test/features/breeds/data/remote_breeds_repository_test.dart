import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/remote_breeds_repository.dart';

import '../../../fakes/fake_breeds_api.dart';
import '../../../fakes/fake_breeds_repository.dart';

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
      final api = FakeBreedsApi(error: const ServerException(429));
      await expectLater(
        RemoteBreedsRepository(api).search(query: 'ab', page: 0, limit: 25),
        throwsA(isA<ServerException>()),
      );
    });

    test('getById propagates the AppException without wrapping it', () async {
      final api = FakeBreedsApi(error: const ServerException(404));
      await expectLater(
        RemoteBreedsRepository(api).getById('nope'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  test(
    'keeps all 107 real breeds, imageless and origin-less included',
    () async {
      final raw =
          jsonDecode(File('test/fixtures/breeds.json').readAsStringSync())
              as List<dynamic>;
      final parsed = [
        for (final element in raw)
          Breed.fromJson(element as Map<String, dynamic>),
      ];
      final repository = RemoteBreedsRepository(FakeBreedsApi(breeds: parsed));

      final page = await repository.getPage(page: 0, limit: 1000);

      expect(
        page.items.map((breed) => breed.id),
        parsed.map((breed) => breed.id),
      );
      expect(page.items, hasLength(107));
      expect(page.items.where((breed) => breed.imageUrl == null), isNotEmpty);
      expect(page.items.where((breed) => breed.origin == null), isNotEmpty);
    },
  );

  test('breedsRepositoryProvider can be overridden with a fake', () async {
    final fake = FakeBreedsRepository(breeds: [_a]);
    final container = ProviderContainer(
      overrides: [breedsRepositoryProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);

    final page = await container
        .read(breedsRepositoryProvider)
        .getPage(page: 0, limit: 25);

    expect(page.items, [_a]);
    expect(fake.pageCalls, 1);
  });

  group('FakeBreedsRepository', () {
    test('counts each read separately', () async {
      final fake = FakeBreedsRepository(breeds: [_a, _b]);

      await fake.getPage(page: 0, limit: 25);
      await fake.getPage(page: 1, limit: 25);
      await fake.search(query: 'a', page: 0, limit: 25);
      await fake.getById('a');

      expect(fake.pageCalls, 2);
      expect(fake.searchCalls, 1);
      expect(fake.byIdCalls, 1);
    });

    test('throws the injected error and still counts the call', () async {
      final fake = FakeBreedsRepository(error: const NetworkException());

      await expectLater(
        fake.getPage(page: 0, limit: 25),
        throwsA(isA<NetworkException>()),
      );

      expect(fake.pageCalls, 1);
    });

    test(
      'two instances with the same arguments return identical lists',
      () async {
        final one = await FakeBreedsRepository(
          breeds: [_a, _b],
        ).getPage(page: 0, limit: 25);
        final two = await FakeBreedsRepository(
          breeds: [_a, _b],
        ).getPage(page: 0, limit: 25);

        expect(
          one.items.map((breed) => breed.id),
          two.items.map((breed) => breed.id),
        );
      },
    );
  });
}
