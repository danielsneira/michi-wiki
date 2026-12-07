import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_router.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/atoms/breed_card_skeleton.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';
import '../../../helpers/ui_test_helpers.dart';

/// The landing asks the endpoint once the debounce window closes; the window
/// comes from the token, so tuning it never breaks this file.
final Duration _afterDebounce =
    AppDurations.searchDebounce + const Duration(milliseconds: 1);

/// Three columns wide: every breed of the fixture list fits on one row, so a
/// card count is not a viewport artefact.
const Size _wideSurface = Size(1200, 900);

Breed _breed(
  int index, {
  String? name,
  String? origin = 'Egypt',
  int? intelligence = 3,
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

/// Three breeds with distinct data, so a value swap cannot pass unnoticed.
final List<Breed> _threeBreeds = [
  _breed(1, name: 'Persian', origin: 'Iran', intelligence: 3),
  _breed(2, name: 'Siamese', origin: 'Thailand', intelligence: 4),
  _breed(3, name: 'Sphynx', origin: 'Egypt', intelligence: 5),
];

/// Twenty breeds: the grid overflows the 800 px surface, so the pull gesture
/// really overscrolls the list.
final List<Breed> _manyBreeds = [for (var i = 1; i <= 20; i++) _breed(i)];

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

/// Mounts the real router and the real theme with the platform under test.
Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required IBreedsRepository repository,
  required TargetPlatform platform,
  String location = AppRoutes.breeds,
  Size size = const Size(400, 900),
  bool settle = true,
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
  router.go(location);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // Two frames: one resolves the navigation, one paints the screen.
    await tester.pump();
    await tester.pump();
  }
  return router;
}

/// A pull down slow enough that both refresh branches arm their threshold: a
/// single synthetic move is not always enough for the scroll view to accept the
/// drag.
Future<void> _pullDown(WidgetTester tester) async {
  final rect = tester.getRect(find.byKey(BreedGrid.scrollKey));
  final gesture = await tester.startGesture(
    Offset(rect.center.dx, rect.top + 20),
  );
  await gesture.moveBy(const Offset(0, 250));
  await tester.pump();
  await gesture.moveBy(const Offset(0, 250));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

/// The [Page] objects the router handed to the navigator.
List<Page<dynamic>> _pages(WidgetTester tester) =>
    tester.widget<Navigator>(find.byType(Navigator).first).pages;

/// Every string the cards paint, in tree order: equal lists on both platforms
/// prove the adaptive layer changes the look, never the data.
List<String> _cardTexts(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(of: find.byType(BreedCard), matching: find.byType(Text)),
    )
    .map((text) => text.data ?? '')
    .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('iOS', () {
    testWidgets('the landing uses the Cupertino search, skeleton and refresh', (
      tester,
    ) async {
      final repository = _PendingRepository(_threeBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.iOS,
        size: _wideSurface,
        settle: false,
      );

      expect(find.byType(CupertinoSearchTextField), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text(AppStrings.searchHint), findsOneWidget);
      // The load paints the list structure, not a platform spinner: the
      // skeleton is the same on both branches.
      expect(find.byType(BreedCardSkeleton), findsNWidgets(3));
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppBar), findsNothing);

      repository.completer.complete(pageOf(repository.breeds));
      await tester.pumpAndSettle();

      // The refresh control is a zero-extent sliver until the pull, so the
      // scroll view's own sliver list is what proves which branch was built.
      final scroll = tester.widget<CustomScrollView>(
        find.byKey(BreedGrid.scrollKey),
      );
      expect(scroll.slivers.first, isA<CupertinoSliverRefreshControl>());
      expect(find.byType(RefreshIndicator), findsNothing);
      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(repository.pageCalls, 1);
    });

    testWidgets('every page uses the Cupertino page transition', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        platform: TargetPlatform.iOS,
      );

      expect(_pages(tester), everyElement(isA<CupertinoPage<dynamic>>()));
      expect(_pages(tester).whereType<MaterialPage<dynamic>>(), isEmpty);
    });

    testWidgets('the detail bar is the Cupertino bar and its back pops', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: _threeBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.iOS,
      );

      await tester.tap(find.text(AppStrings.moreActionLabel).first);
      await tester.pumpAndSettle();

      expect(find.byType(BreedDetailScreen), findsOneWidget);
      expect(find.byType(CupertinoNavigationBar), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(
        find.byType(CupertinoNavigationBarBackButton),
        findsOneWidget,
        reason: 'the back must come from the Cupertino bar component',
      );
      expect(find.byType(BackButton), findsNothing);
      expect(_pages(tester), everyElement(isA<CupertinoPage<dynamic>>()));

      await tester.tap(find.byType(CupertinoNavigationBarBackButton));
      await tester.pumpAndSettle();

      expect(find.byType(LandingScreen), findsOneWidget);
      expect(find.byType(BreedDetailScreen), findsNothing);
      expect(repository.pageCalls, 1);
    });

    testWidgets('a failed load shows the Cupertino alert and retries', (
      tester,
    ) async {
      final repository = _RetryRepository(_threeBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.iOS,
        size: _wideSurface,
      );

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
      expect(repository.pageCalls, 1);

      repository.failure = null;
      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(repository.pageCalls, 2);
    });

    testWidgets('pull to refresh reloads the list through the same provider', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: _manyBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.iOS,
        size: const Size(400, 800),
      );
      expect(repository.pageCalls, 1);

      await _pullDown(tester);

      expect(repository.pageCalls, 2);
    });
  });

  group('Android', () {
    testWidgets('the landing uses the Material search, skeleton and refresh', (
      tester,
    ) async {
      final repository = _PendingRepository(_threeBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.android,
        size: _wideSurface,
        settle: false,
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(CupertinoSearchTextField), findsNothing);
      expect(find.text(AppStrings.searchHint), findsOneWidget);
      expect(find.byType(BreedCardSkeleton), findsNWidgets(3));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);

      repository.completer.complete(pageOf(repository.breeds));
      await tester.pumpAndSettle();

      expect(find.byType(RefreshIndicator), findsOneWidget);
      final scroll = tester.widget<CustomScrollView>(
        find.byKey(BreedGrid.scrollKey),
      );
      expect(
        scroll.slivers.whereType<CupertinoSliverRefreshControl>(),
        isEmpty,
      );
      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(repository.pageCalls, 1);
    });

    testWidgets('every page uses the Material page transition', (tester) async {
      await _pumpApp(
        tester,
        repository: FakeBreedsRepository(breeds: _threeBreeds),
        platform: TargetPlatform.android,
      );

      expect(_pages(tester), everyElement(isA<MaterialPage<dynamic>>()));
      expect(_pages(tester).whereType<CupertinoPage<dynamic>>(), isEmpty);
    });

    testWidgets('the detail bar is the Material bar and its back pops', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: _threeBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.android,
      );

      await tester.tap(find.text(AppStrings.moreActionLabel).first);
      await tester.pumpAndSettle();

      expect(find.byType(BreedDetailScreen), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(CupertinoNavigationBar), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
      expect(_pages(tester), everyElement(isA<MaterialPage<dynamic>>()));

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(LandingScreen), findsOneWidget);
      expect(find.byType(BreedDetailScreen), findsNothing);
      expect(repository.pageCalls, 1);
    });

    testWidgets('a failed load shows the Material alert and retries', (
      tester,
    ) async {
      final repository = _RetryRepository(_threeBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.android,
        size: _wideSurface,
      );

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
      expect(repository.pageCalls, 1);

      repository.failure = null;
      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(find.byType(BreedCard), findsNWidgets(3));
      expect(repository.pageCalls, 2);
    });

    testWidgets('pull to refresh reloads the list through the same provider', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: _manyBreeds);
      await _pumpApp(
        tester,
        repository: repository,
        platform: TargetPlatform.android,
        size: const Size(400, 800),
      );
      expect(repository.pageCalls, 1);

      await _pullDown(tester);

      expect(repository.pageCalls, 2);
    });
  });

  group('parity', () {
    testWidgets('both platforms render the same list with the same values', (
      tester,
    ) async {
      final perPlatform = <TargetPlatform, List<String>>{};
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        final repository = FakeBreedsRepository(breeds: _threeBreeds);
        await _pumpApp(
          tester,
          repository: repository,
          platform: platform,
          size: _wideSurface,
        );

        expect(find.byType(BreedCard), findsNWidgets(3));
        expect(repository.pageCalls, 1);
        perPlatform[platform] = _cardTexts(tester);
      }

      expect(
        perPlatform[TargetPlatform.iOS],
        perPlatform[TargetPlatform.android],
      );
      expect(perPlatform[TargetPlatform.iOS], [
        'Persian',
        AppStrings.moreActionLabel,
        AppStrings.originLabel,
        'Iran',
        AppStrings.intelligenceLabel,
        '3',
        'Siamese',
        AppStrings.moreActionLabel,
        AppStrings.originLabel,
        'Thailand',
        AppStrings.intelligenceLabel,
        '4',
        'Sphynx',
        AppStrings.moreActionLabel,
        AppStrings.originLabel,
        'Egypt',
        AppStrings.intelligenceLabel,
        '5',
      ]);
    });

    testWidgets('typing searches on both platforms without re-reading a page', (
      tester,
    ) async {
      for (final platform in const [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ]) {
        final repository = FakeBreedsRepository(breeds: _threeBreeds);
        await _pumpApp(tester, repository: repository, platform: platform);

        await tester.enterText(find.byKey(LandingSearchField.fieldKey), 'siam');
        await tester.pump(_afterDebounce);
        await tester.pump();

        expect(find.byType(BreedCard), findsOneWidget, reason: '$platform');
        expect(find.text('Siamese'), findsOneWidget, reason: '$platform');
        expect(
          repository.lastSearchQuery,
          'siam',
          reason: 'the query leaves for the endpoint on $platform',
        );
        expect(repository.pageCalls, 1, reason: '$platform');

        // The scope outlives the pump between the two platforms, so the search
        // text is cleared here: the next iteration must start from the list,
        // not from the previous platform's query.
        await tester.tap(find.byKey(LandingSearchField.clearButtonKey));
        await tester.pump(_afterDebounce);
        await tester.pump();
      }
    });
  });
}
