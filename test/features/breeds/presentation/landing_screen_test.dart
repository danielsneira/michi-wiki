import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_router.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/atoms/breed_card_skeleton.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';
import '../../../helpers/ui_test_helpers.dart';

/// The landing asks the endpoint once the window in `AppDurations` closes. The
/// window comes from the token, so tuning it never breaks this file.
const Duration _debounce = AppDurations.searchDebounce;
final Duration _afterDebounce =
    AppDurations.searchDebounce + const Duration(milliseconds: 1);

Breed _breed(
  int index, {
  String? name,
  String? origin = 'Egypt',
  int? intelligence,
  String? imageUrl = 'https://example.test/cat.jpg',
}) {
  final label = index.toString().padLeft(2, '0');
  return Breed(
    id: 'breed-$label',
    name: name ?? 'Breed $label',
    description: 'Description $label',
    temperament: 'Temperament $label',
    lifeSpan: '12-15',
    origin: origin,
    intelligence: intelligence,
    imageUrl: imageUrl,
  );
}

/// Three breeds whose names exercise the name-only, case-insensitive filter.
final List<Breed> _threeBreeds = [
  _breed(1, name: 'Persian', origin: 'Iran'),
  _breed(2, name: 'Siamese', origin: 'Thailand'),
  _breed(3, name: 'Sphynx', origin: 'Egypt'),
];

/// Completes only when the test says so: the loading state stays observable.
final class _PendingRepository extends BreedsRepositoryStub {
  _PendingRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<BreedsPage> completer = Completer<BreedsPage>();
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    pageCalls++;
    return completer.future;
  }
}

/// Fails until [failure] is cleared, which is exactly what a retry needs.
final class _RetryRepository extends BreedsRepositoryStub {
  _RetryRepository(this.breeds);

  final List<Breed> breeds;
  AppException? failure = const NetworkException();
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    final error = failure;
    if (error != null) throw error;
    return pageOf(breeds, page: page, limit: limit);
  }
}

/// Answers the first call at once and keeps every later one in flight, so the
/// loading state stays observable while the list is still on screen.
final class _SlowSecondFetchRepository extends BreedsRepositoryStub {
  _SlowSecondFetchRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<BreedsPage> pending = Completer<BreedsPage>();
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    pageCalls++;
    if (pageCalls == 1) {
      return Future<BreedsPage>.syncValue(
        pageOf(breeds, page: page, limit: limit),
      );
    }
    return pending.future;
  }
}

/// Paginates like the endpoint and keeps every page after the first in flight:
/// the footer skeleton and the double-trigger guard are both observable, and no
/// second read can sneak in while the first one is unanswered.
final class _PendingNextPageRepository extends BreedsRepositoryStub {
  _PendingNextPageRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<BreedsPage> pending = Completer<BreedsPage>();
  final List<int> requestedPages = <int>[];

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    requestedPages.add(page);
    if (page > 0) return pending.future;
    final start = page * limit;
    return Future<BreedsPage>.syncValue(
      BreedsPage(
        items: breeds.sublist(start, math.min(start + limit, breeds.length)),
        page: page,
        limit: limit,
        totalCount: breeds.length,
      ),
    );
  }
}

/// Mounts the real router and theme over a scope the test owns.
Future<GoRouter> _pumpLanding(
  WidgetTester tester, {
  required IBreedsRepository repository,
  Size size = const Size(1200, 900),
  bool settle = true,
  TargetPlatform platform = TargetPlatform.android,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  final router = createAppRouter();
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        breedsRepositoryProvider.overrideWithValue(repository),
        networkImageFactoryProvider.overrideWithValue(
          FakeNetworkImageFactory().call,
        ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light.copyWith(platform: platform),
        routerConfig: router,
      ),
    ),
  );
  router.go(AppRoutes.breeds);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // Two frames: one resolves the navigation, one paints the landing.
    await tester.pump();
    await tester.pump();
  }
  return router;
}

/// Focus owner behind the search input, whatever platform draws it.
FocusNode _searchFocus(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(LandingSearchField.fieldKey),
        matching: find.byType(EditableText),
      ),
    )
    .focusNode;

/// Types [query] in the search field and waits out the debounce.
Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byKey(LandingSearchField.fieldKey), query);
  await tester.pump(_afterDebounce);
  await tester.pump();
}

List<String> _renderedNames(WidgetTester tester) => tester
    .widgetList<BreedCard>(find.byType(BreedCard))
    .map((card) => card.breed.name)
    .toList();

/// Cards sharing a top edge belong to the same grid row.
void _expectColumns(WidgetTester tester, int expected) {
  final cards = find.byType(BreedCard);
  final perRow = <double, int>{};
  for (var i = 0; i < cards.evaluate().length; i++) {
    final top = tester.getTopLeft(cards.at(i)).dy.roundToDouble();
    perRow[top] = (perRow[top] ?? 0) + 1;
  }
  expect(perRow.values.reduce(math.max), expected);
}

void _expectPhotoAspect(WidgetTester tester) {
  final size = tester.getSize(find.byType(AppNetworkImage).first);
  expect(size.width / size.height, closeTo(1.5, 0.01));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('list', () {
    testWidgets('renders the repository breeds in their own order', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(400, 2400),
      );

      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(_renderedNames(tester), ['Persian', 'Siamese', 'Sphynx']);

      final first = tester.getTopLeft(find.text('Persian')).dy;
      final second = tester.getTopLeft(find.text('Siamese')).dy;
      final third = tester.getTopLeft(find.text('Sphynx')).dy;
      expect(first, lessThan(second));
      expect(second, lessThan(third));
    });

    testWidgets('a card shows the name, Más... and the foot labels', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(
          breeds: [_breed(1, name: 'Persian', intelligence: 3)],
        ),
      );

      expect(find.text('Persian'), findsOneWidget);
      expect(find.text(AppStrings.moreActionLabel), findsOneWidget);
      expect(find.text(AppStrings.originLabel), findsOneWidget);
      expect(find.text(AppStrings.intelligenceLabel), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('twenty breeds scroll down to the last card with no overflow', (
      tester,
    ) async {
      final breeds = [for (var i = 1; i <= 20; i++) _breed(i)];
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: breeds),
        size: const Size(400, 800),
      );
      expect(tester.takeException(), isNull);

      await tester.dragUntilVisible(
        find.text('Breed 20'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      expect(find.text('Breed 20'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a breed without a photo shows the design system placeholder', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(
          breeds: [_breed(1, name: 'Persian', imageUrl: null)],
        ),
      );

      expect(find.byKey(AppNetworkImage.placeholderKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a breed without intelligence draws no intelligence cell', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(
          breeds: [_breed(1, name: 'Persian', intelligence: null)],
        ),
      );

      expect(find.text(AppStrings.originLabel), findsOneWidget);
      expect(find.text(AppStrings.intelligenceLabel), findsNothing);
      expect(find.text('null'), findsNothing);
    });

    testWidgets('a card with no foot data keeps the height of a full card', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(
          breeds: [
            _breed(1, name: 'Persian', intelligence: 3),
            _breed(2, name: 'Siamese', origin: null, intelligence: null),
          ],
        ),
        size: const Size(800, 900),
      );

      final full = tester.getSize(find.byType(BreedCard).at(0)).height;
      final empty = tester.getSize(find.byType(BreedCard).at(1)).height;
      expect(empty, closeTo(full, 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Más... opens the breed detail and going back does not refetch',
      (tester) async {
        final repository = FakeBreedsRepository(breeds: _threeBreeds);
        final router = await _pumpLanding(tester, repository: repository);
        expect(repository.pageCalls, 1);

        await tester.tap(find.text(AppStrings.moreActionLabel).first);
        await tester.pumpAndSettle();

        final detail = tester.widget<BreedDetailScreen>(
          find.byType(BreedDetailScreen),
        );
        expect(detail.id, 'breed-01');
        expect(find.byType(BreedCard), findsNothing);

        router.pop();
        await tester.pumpAndSettle();

        expect(find.byType(BreedCard), findsNWidgets(3));
        expect(repository.pageCalls, 1);
      },
    );
  });

  group('search', () {
    testWidgets('the header shows the placeholder and no clear button', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
      );

      expect(find.text(AppStrings.searchHint), findsOneWidget);
      expect(find.byKey(LandingSearchField.clearButtonKey), findsNothing);
    });

    testWidgets('typing siam asks the search endpoint after the debounce', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: _threeBreeds);
      await _pumpLanding(tester, repository: repository);

      await _search(tester, 'siam');

      expect(_renderedNames(tester), ['Siamese']);
      // The filter is server-side now: the query left, the page did not.
      expect(repository.lastSearchQuery, 'siam');
      expect(repository.pageCalls, 1);
    });

    testWidgets('the search does not care about case', (tester) async {
      final repository = FakeBreedsRepository(breeds: _threeBreeds);
      await _pumpLanding(tester, repository: repository);

      await _search(tester, 'SIAM');

      expect(_renderedNames(tester), ['Siamese']);
      expect(repository.lastSearchQuery, 'SIAM');
    });

    testWidgets('the search waits for the debounce window', (tester) async {
      final repository = FakeBreedsRepository(breeds: _threeBreeds);
      await _pumpLanding(tester, repository: repository);

      await tester.enterText(find.byKey(LandingSearchField.fieldKey), 'siam');
      await tester.pump(_debounce - const Duration(milliseconds: 100));
      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(repository.searchCalls, 0);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(_renderedNames(tester), ['Siamese']);
    });

    testWidgets('a query that only matches a country returns no card', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
      );

      await _search(tester, 'egypt');

      expect(find.byType(BreedCard), findsNothing);
      expect(find.text(AppStrings.emptySearchMessage('egypt')), findsOneWidget);
    });

    testWidgets('zzz shows the quoted query and zero cards', (tester) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
      );

      await _search(tester, 'zzz');

      expect(find.text('No se encontraron razas para "zzz"'), findsOneWidget);
      expect(find.text(AppStrings.emptySearchHint), findsOneWidget);
      expect(find.byType(BreedCard), findsNothing);
      // Zero results is not a failure: there is nothing to retry.
      expect(find.text(AppStrings.retryActionLabel), findsNothing);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('the clear button restores the full list', (tester) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
      );

      await _search(tester, 'siam');
      expect(find.byKey(LandingSearchField.clearButtonKey), findsOneWidget);

      await tester.tap(find.byKey(LandingSearchField.clearButtonKey));
      await tester.pump(_afterDebounce);
      await tester.pump();

      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(find.byKey(LandingSearchField.clearButtonKey), findsNothing);
    });

    testWidgets('typing spends one search per stabilized query, never a page', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: _threeBreeds);
      await _pumpLanding(tester, repository: repository);

      await _search(tester, 'siam');
      await _search(tester, 'sph');
      await _search(tester, 'zzz');

      expect(repository.searchCalls, 3);
      expect(
        repository.pageCalls,
        1,
        reason: 'the list is read once; typing only searches',
      );
    });
  });

  group('keyboard', () {
    for (final platform in const [TargetPlatform.iOS, TargetPlatform.android]) {
      testWidgets('dragging the grid dismisses the keyboard on $platform', (
        tester,
      ) async {
        await _pumpLanding(
          tester,
          repository: FakeBreedsRepository(
            breeds: List<Breed>.generate(30, (index) => _breed(index + 1)),
          ),
          size: const Size(400, 800),
          platform: platform,
        );

        await tester.tap(find.byKey(LandingSearchField.fieldKey));
        await tester.pump();
        expect(_searchFocus(tester).hasFocus, isTrue);

        await tester.drag(
          find.byKey(BreedGrid.scrollKey),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();

        expect(_searchFocus(tester).hasFocus, isFalse);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('layout', () {
    testWidgets('one column below the compact breakpoint', (tester) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(400, 900),
      );

      _expectColumns(tester, 1);
      _expectPhotoAspect(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('two columns between compact and medium', (tester) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(800, 900),
      );

      _expectColumns(tester, 2);
      _expectPhotoAspect(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('three columns above the medium breakpoint', (tester) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(1200, 900),
      );

      _expectColumns(tester, 3);
      _expectPhotoAspect(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('exactly 1024 logical pixels still lays out two columns', (
      tester,
    ) async {
      // The medium range is inclusive at its upper edge: a tablet viewport of
      // 1024 px wide must not jump to the three column grid.
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(1024, 1366),
      );

      _expectColumns(tester, 2);
      _expectPhotoAspect(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a compact phone in landscape raises the grid to two columns', (
      tester,
    ) async {
      // 568 logical pixels is `compact`, so the width alone would say one
      // column; on its side the same phone shows two.
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(568, 320),
      );

      _expectColumns(tester, 2);
      _expectPhotoAspect(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a medium phone in landscape keeps its two columns', (
      tester,
    ) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(852, 393),
      );

      _expectColumns(tester, 2);
      _expectPhotoAspect(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a portrait phone keeps the single column', (tester) async {
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(390, 844),
      );

      _expectColumns(tester, 1);
      _expectPhotoAspect(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a landscape tablet keeps the columns its width gives it', (
      tester,
    ) async {
      // The floor is a minimum, not a cap: 1200 logical pixels stays at three.
      await _pumpLanding(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        size: const Size(1200, 900),
      );

      _expectColumns(tester, 3);
    });

    testWidgets('the order survives every breakpoint', (tester) async {
      for (final size in const [
        Size(400, 900),
        Size(800, 900),
        Size(1200, 900),
      ]) {
        await _pumpLanding(
          tester,
          repository: FakeBreedsRepository(breeds: _threeBreeds),
          size: size,
        );

        final names = _renderedNames(tester);
        expect(
          names,
          _threeBreeds.take(names.length).map((breed) => breed.name).toList(),
          reason: 'order changed at ${size.width} logical pixels',
        );
      }
    });
  });

  group('breakpoints', () {
    test('600 logical pixels opens the medium range', () {
      expect(BreedGrid.columnsFor(600), 2);
    });

    test('1024 logical pixels is still medium', () {
      expect(BreedGrid.columnsFor(1024), 2);
    });

    test('1025 logical pixels opens the expanded range', () {
      expect(BreedGrid.columnsFor(1025), 3);
    });

    test('599.9 logical pixels stays compact', () {
      expect(BreedGrid.columnsFor(599.9), 1);
    });

    test('landscape raises a compact width to two columns', () {
      expect(
        AppSpacing.listColumns(
          logicalWidth: 568,
          orientation: Orientation.landscape,
        ),
        2,
      );
      expect(
        AppSpacing.listColumns(
          logicalWidth: 568,
          orientation: Orientation.portrait,
        ),
        1,
      );
    });

    test('the landscape floor never reduces a wider grid', () {
      expect(
        AppSpacing.listColumns(
          logicalWidth: 1200,
          orientation: Orientation.landscape,
        ),
        3,
      );
    });
  });

  group('pagination', () {
    testWidgets('reaching the end asks the next page and shows its cards', (
      tester,
    ) async {
      final repository = PagedBreedsRepository([
        for (var index = 1; index <= 30; index++) _breed(index),
      ]);
      await _pumpLanding(
        tester,
        repository: repository,
        size: const Size(400, 800),
      );
      expect(repository.pageRequests.map((request) => request.page), [0]);

      await tester.dragUntilVisible(
        find.text('Breed 25'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      expect(repository.pageRequests.map((request) => request.page), [0, 1]);

      await tester.dragUntilVisible(
        find.text('Breed 30'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      expect(
        repository.pageRequests.map((request) => request.page),
        [0, 1],
        reason: 'hasMore is false at 30 of 30: the list ends there',
      );
    });

    testWidgets('a list with no more pages spends no request at the end', (
      tester,
    ) async {
      final repository = PagedBreedsRepository([
        for (var index = 1; index <= 25; index++) _breed(index),
      ]);
      await _pumpLanding(
        tester,
        repository: repository,
        size: const Size(400, 800),
      );
      expect(repository.pageRequests, hasLength(1));

      await tester.dragUntilVisible(
        find.text('Breed 25'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      expect(
        repository.pageRequests,
        hasLength(1),
        reason: '25 items of the 25 the server counted',
      );
    });

    testWidgets('the page in flight paints skeletons and cannot fire twice', (
      tester,
    ) async {
      final repository = _PendingNextPageRepository([
        for (var index = 1; index <= 30; index++) _breed(index),
      ]);
      await _pumpLanding(
        tester,
        repository: repository,
        size: const Size(400, 800),
      );

      await tester.dragUntilVisible(
        find.text('Breed 25'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      await tester.pump();

      expect(repository.requestedPages, [0, 1]);
      expect(find.byType(BreedCardSkeleton), findsNWidgets(3));
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // The list keeps scrolling while the page is in flight: the state's
      // `isLoadingMore` is what stops a second request.
      await tester.drag(find.byKey(BreedGrid.scrollKey), const Offset(0, -800));
      await tester.pump();

      expect(
        repository.requestedPages,
        [0, 1],
        reason: 'one page in flight at a time, whatever the scroll does',
      );

      repository.pending.complete(
        BreedsPage(
          items: [for (var index = 26; index <= 30; index++) _breed(index)],
          page: 1,
          limit: ApiConstants.breedsPageSize,
          totalCount: 30,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BreedCardSkeleton), findsNothing);
      await tester.dragUntilVisible(
        find.text('Breed 30'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      expect(find.text('Breed 30'), findsOneWidget);
    });

    testWidgets('a failed page is not retried by scrolling', (tester) async {
      final repository = PagedBreedsRepository([
        for (var index = 1; index <= 30; index++) _breed(index),
      ]);
      await _pumpLanding(
        tester,
        repository: repository,
        size: const Size(400, 800),
      );
      expect(repository.pageRequests, hasLength(1));

      repository.error = const NetworkException();
      await tester.dragUntilVisible(
        find.text('Breed 25'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      await tester.pump();
      await tester.pump();

      expect(
        repository.pageRequests,
        hasLength(2),
        reason: 'the end of the list attempts the page exactly once',
      );
      expect(
        find.text('Breed 25'),
        findsOneWidget,
        reason: 'a failed page never empties the list',
      );

      // Sitting at the end of a failed list must not hammer the endpoint: an
      // error is not a page in flight, so the proximity trigger does not fire.
      await tester.drag(find.byKey(BreedGrid.scrollKey), const Offset(0, -600));
      await tester.pump();
      await tester.pump();

      expect(repository.pageRequests, hasLength(2));
    });
  });

  group('states', () {
    testWidgets('the skeleton shows before the list resolves', (tester) async {
      final repository = _PendingRepository(_threeBreeds);
      await _pumpLanding(tester, repository: repository, settle: false);

      expect(find.byType(BreedCardSkeleton), findsNWidgets(3));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(BreedCard), findsNothing);

      repository.completer.complete(pageOf(_threeBreeds));
      await tester.pumpAndSettle();

      expect(find.byType(BreedCardSkeleton), findsNothing);
      expect(find.byType(BreedCard), findsNWidgets(3));
    });

    testWidgets('a NetworkException shows its message and retries', (
      tester,
    ) async {
      final repository = _RetryRepository(_threeBreeds);
      await _pumpLanding(tester, repository: repository);

      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
      expect(find.byType(BreedCard), findsNothing);
      expect(repository.pageCalls, 1);

      repository.failure = null;
      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pump();

      expect(find.byType(BreedCardSkeleton), findsNWidgets(3));

      await tester.pumpAndSettle();

      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(find.text(AppStrings.errorNetworkMessage), findsNothing);
      expect(repository.pageCalls, 2);
    });

    testWidgets('a refresh that lands while the request is in flight spends '
        'no second request', (tester) async {
      final repository = _SlowSecondFetchRepository(_threeBreeds);
      // Three columns: the whole fixture list fits on screen, so the card count
      // below is not a viewport artefact.
      await _pumpLanding(tester, repository: repository);
      expect(repository.pageCalls, 1);

      // The pull gesture fires this very action, taken from the grid while it
      // is still mounted.
      final refresh = tester
          .widget<BreedGrid>(find.byType(BreedGrid))
          .onRefresh;

      unawaited(refresh());
      await tester.pump();

      expect(repository.pageCalls, 2);
      expect(find.byType(BreedCardSkeleton), findsNWidgets(3));

      // The free plan allows 10 requests per minute: a second pull while the
      // first one is still running must not spend another one.
      await refresh();
      expect(repository.pageCalls, 2);

      repository.pending.complete(pageOf(_threeBreeds));
      await tester.pumpAndSettle();

      expect(repository.pageCalls, 2);
      expect(find.byType(BreedCard), findsNWidgets(3));
    });
  });
}
