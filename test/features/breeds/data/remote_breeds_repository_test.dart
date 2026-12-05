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
  test('returns the same breeds in the same order', () async {
    final repo = RemoteBreedsRepository(FakeBreedsApi(breeds: [_b, _a]));
    expect(await repo.fetchBreeds(), [_b, _a]);
  });

  test('propagates the AppException without wrapping it', () async {
    const failure = NetworkException();
    final repo = RemoteBreedsRepository(FakeBreedsApi(error: failure));
    await expectLater(repo.fetchBreeds(), throwsA(same(failure)));
  });

  test(
    'keeps all 107 real breeds, imageless and origin-less included',
    () async {
      final raw =
          jsonDecode(File('test/fixtures/breeds.json').readAsStringSync())
              as List<dynamic>;
      final parsed = [
        for (final e in raw) Breed.fromJson(e as Map<String, dynamic>),
      ];
      final repo = RemoteBreedsRepository(FakeBreedsApi(breeds: parsed));
      final result = await repo.fetchBreeds();
      expect(result.map((b) => b.id), parsed.map((b) => b.id));
      expect(result, hasLength(107));
      expect(result.where((b) => b.imageUrl == null), isNotEmpty);
      expect(result.where((b) => b.origin == null), isNotEmpty);
    },
  );

  test('breedsRepositoryProvider can be overridden with a fake', () async {
    final fake = FakeBreedsRepository(breeds: [_a]);
    final container = ProviderContainer(
      overrides: [breedsRepositoryProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);
    expect(await container.read(breedsRepositoryProvider).fetchBreeds(), [_a]);
    expect(fake.fetchCalls, 1);
  });

  group('FakeBreedsRepository', () {
    test('counts calls', () async {
      final fake = FakeBreedsRepository(breeds: [_a]);
      await fake.fetchBreeds();
      await fake.fetchBreeds();
      expect(fake.fetchCalls, 2);
    });

    test('throws the injected error and still counts the call', () async {
      const failure = NetworkException();
      final fake = FakeBreedsRepository(error: failure);
      await expectLater(fake.fetchBreeds(), throwsA(same(failure)));
      expect(fake.fetchCalls, 1);
    });

    test(
      'two instances with the same arguments return identical lists',
      () async {
        final one = await FakeBreedsRepository(breeds: [_a, _b]).fetchBreeds();
        final two = await FakeBreedsRepository(breeds: [_a, _b]).fetchBreeds();
        expect(one.map((b) => b.id), two.map((b) => b.id));
      },
    );
  });
}
