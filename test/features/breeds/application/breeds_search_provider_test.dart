import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';

import '../../../fakes/fake_breeds_repository.dart';

Breed breed(String name, {String? origin}) => Breed(
  id: name,
  name: name,
  description: 'd',
  temperament: 't',
  lifeSpan: '1',
  origin: origin,
);

final List<Breed> testBreeds = [
  breed('Persian', origin: 'Iran'),
  breed('Persian Chinchilla', origin: 'Iran'),
  breed('Siamese', origin: 'Thailand'),
  breed('Sphynx', origin: 'Egypt'),
];

const debounce = Duration(milliseconds: 250);

ProviderContainer makeContainer(FakeBreedsRepository fake) {
  final container = ProviderContainer(
    overrides: [breedsRepositoryProvider.overrideWithValue(fake)],
  );
  addTearDown(container.dispose);
  return container;
}

/// Types [query], waits out the debounce and returns the visible names.
Future<List<String>> search(
  WidgetTester tester,
  ProviderContainer c,
  String query,
) async {
  c.read(breedsSearchQueryProvider.notifier).set(query);
  await tester.pump(debounce + const Duration(milliseconds: 1));
  return c
      .read(filteredBreedsProvider)
      .requireValue
      .map((b) => b.name)
      .toList();
}

void main() {
  group('BreedsNotifier', () {
    test('loads the list from the repository, in order', () async {
      final c = makeContainer(FakeBreedsRepository(breeds: testBreeds));
      expect(await c.read(breedsNotifierProvider.future), testBreeds);
    });

    test('keeps the NetworkException as AsyncError', () async {
      final c = makeContainer(
        FakeBreedsRepository(error: const NetworkException()),
      );
      final sub = c.listen(breedsNotifierProvider, (_, _) {});
      addTearDown(sub.close);
      await expectLater(
        c.read(breedsNotifierProvider.future),
        throwsA(isA<NetworkException>()),
      );
      final state = c.read(breedsNotifierProvider);
      expect(state.hasError, isTrue);
      expect(state.error, isA<NetworkException>());
    });

    test('invalidate reloads exactly once more', () async {
      final fake = FakeBreedsRepository(breeds: testBreeds);
      final c = makeContainer(fake);
      await c.read(breedsNotifierProvider.future);
      expect(fake.fetchCalls, 1);
      c.invalidate(breedsNotifierProvider);
      await c.read(breedsNotifierProvider.future);
      expect(fake.fetchCalls, 2);
    });
  });

  group('filteredBreedsProvider', () {
    late FakeBreedsRepository fake;
    late ProviderContainer c;
    late ProviderSubscription<AsyncValue<List<Breed>>> sub;

    Future<void> start(WidgetTester tester) async {
      fake = FakeBreedsRepository(breeds: testBreeds);
      c = makeContainer(fake);
      sub = c.listen(filteredBreedsProvider, (_, _) {});
      addTearDown(sub.close);
      await tester.pump(debounce + const Duration(milliseconds: 1));
    }

    testWidgets('partial match', (tester) async {
      await start(tester);
      expect(await search(tester, c, 'pers'), [
        'Persian',
        'Persian Chinchilla',
      ]);
    });

    testWidgets('case insensitive', (tester) async {
      await start(tester);
      final upper = await search(tester, c, 'PERSIAN');
      final lower = await search(tester, c, 'persian');
      expect(upper, lower);
      expect(upper, ['Persian', 'Persian Chinchilla']);
    });

    testWidgets('border spaces do not matter', (tester) async {
      await start(tester);
      expect(await search(tester, c, '  siam  '), ['Siamese']);
    });

    testWidgets('empty query returns everything in order', (tester) async {
      await start(tester);
      await search(tester, c, 'pers');
      expect(await search(tester, c, ''), testBreeds.map((b) => b.name));
    });

    testWidgets('no match is AsyncData([]), not an error', (tester) async {
      await start(tester);
      expect(await search(tester, c, 'zzz'), isEmpty);
      final state = c.read(filteredBreedsProvider);
      expect(state.hasError, isFalse);
      expect(state.hasValue, isTrue);
    });

    testWidgets('a query matching only the country returns nothing', (
      tester,
    ) async {
      await start(tester);
      expect(await search(tester, c, 'egypt'), isEmpty);
    });

    testWidgets('two changes inside the window refilter once, no refetch', (
      tester,
    ) async {
      fake = FakeBreedsRepository(breeds: testBreeds);
      c = makeContainer(fake);
      final values = <List<String>>[];
      sub = c.listen(filteredBreedsProvider, (_, next) {
        values.add(next.requireValue.map((b) => b.name).toList());
      });
      addTearDown(sub.close);
      await tester.pump(debounce + const Duration(milliseconds: 1));
      values.clear();

      final query = c.read(breedsSearchQueryProvider.notifier);
      query.set('p');
      await tester.pump(const Duration(milliseconds: 100));
      query.set('siam');
      await tester.pump();
      // Before the debounce expires the visible list is the previous one.
      expect(
        c.read(filteredBreedsProvider).requireValue.map((b) => b.name),
        testBreeds.map((b) => b.name),
      );
      expect(values, isEmpty);

      await tester.pump(debounce + const Duration(milliseconds: 1));
      expect(values, [
        ['Siamese'],
      ]);
      expect(fake.fetchCalls, 1);
    });
  });
}
