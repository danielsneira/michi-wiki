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
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_empty_state.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';
import '../../../helpers/ui_test_helpers.dart';

/// The search leaves once the debounce window closes; the window comes from the
/// token, so tuning it never breaks this file.
final Duration _afterDebounce =
    AppDurations.searchDebounce + const Duration(milliseconds: 1);

Breed _breed(int index, {String? name}) {
  final label = index.toString().padLeft(2, '0');
  return Breed(
    id: 'breed-$label',
    name: name ?? 'Breed $label',
    description: 'Description $label',
    temperament: 'Temperament $label',
    lifeSpan: '12-15',
    origin: 'Egypt',
  );
}

/// Three breeds whose names make the name-only search observably different from
/// the whole list.
final List<Breed> _threeBreeds = [
  _breed(1, name: 'Persian'),
  _breed(2, name: 'Siamese'),
  _breed(3, name: 'Sphynx'),
];

/// Answers the catalog and lets a test fail the search on its own: losing the
/// connection while a query is on screen must not look like a list that simply
/// ignores what the user typed.
final class _SearchFailingRepository extends BreedsRepositoryStub {
  _SearchFailingRepository(this.breeds);

  final List<Breed> breeds;

  /// Mutable on purpose: a test clears it to prove the retry re-reads.
  AppException? searchError;

  int pageCalls = 0;
  int searchCalls = 0;
  String? lastSearchQuery;

  @override
  List<Breed> get servedBreeds => breeds;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    return pageOf(breeds, page: page, limit: limit);
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    searchCalls++;
    lastSearchQuery = query;
    final failure = searchError;
    if (failure != null) throw failure;
    final needle = query.toLowerCase();
    return pageOf(
      [
        for (final breed in breeds)
          if (breed.name.toLowerCase().contains(needle)) breed,
      ],
      page: page,
      limit: limit,
    );
  }
}

/// Mounts the real router and theme over a scope the test owns.
Future<GoRouter> _pumpLanding(
  WidgetTester tester, {
  required IBreedsRepository repository,
  Size size = const Size(1200, 900),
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
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  router.go(AppRoutes.breeds);
  await tester.pumpAndSettle();
  return router;
}

/// Types [query] in the search field and waits out the debounce.
Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byKey(LandingSearchField.fieldKey), query);
  await tester.pump(_afterDebounce);
  await tester.pump();
}

/// The text the field is holding, whatever platform draws it.
String _fieldText(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(LandingSearchField.fieldKey),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

List<String> _renderedNames(WidgetTester tester) => tester
    .widgetList<BreedCard>(find.byType(BreedCard))
    .map((card) => card.breed.name)
    .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('a failed search', () {
    for (final (failure, message) in const <(AppException, String)>[
      (NetworkException(), AppStrings.errorNetworkMessage),
      (ServerException(500), AppStrings.errorServerMessage),
    ]) {
      testWidgets(
        '${failure.runtimeType} shows its message and keeps the field and its '
        'text',
        (tester) async {
          final repository = _SearchFailingRepository(_threeBreeds);
          await _pumpLanding(tester, repository: repository);
          expect(find.byType(BreedCard), findsNWidgets(3));

          repository.searchError = failure;
          await _search(tester, 'siam');

          expect(repository.lastSearchQuery, 'siam');
          expect(
            find.text(message),
            findsOneWidget,
            reason: 'the user must know why the search produced nothing',
          );
          expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
          expect(_fieldText(tester), 'siam');
          expect(
            find.byType(BreedCard),
            findsNothing,
            reason: 'the previous query is not a search result',
          );
        },
      );
    }

    testWidgets('the retry re-runs the query on screen, not another page', (
      tester,
    ) async {
      final repository = _SearchFailingRepository(_threeBreeds);
      await _pumpLanding(tester, repository: repository);

      repository.searchError = const NetworkException();
      await _search(tester, 'siam');
      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);

      repository.searchError = null;
      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(_renderedNames(tester), ['Siamese']);
      expect(repository.lastSearchQuery, 'siam');
      expect(repository.searchCalls, 2);
      expect(
        repository.pageCalls,
        1,
        reason: 'the retry repeats the search, it does not read page 0',
      );
      expect(find.text(AppStrings.errorNetworkMessage), findsNothing);
    });

    testWidgets('clearing the field recovers without a retry', (tester) async {
      final repository = _SearchFailingRepository(_threeBreeds);
      await _pumpLanding(tester, repository: repository);

      repository.searchError = const NetworkException();
      await _search(tester, 'siam');
      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);

      repository.searchError = null;
      await tester.tap(find.byKey(LandingSearchField.clearButtonKey));
      await tester.pump(_afterDebounce);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.errorNetworkMessage), findsNothing);
      expect(find.byType(BreedCard), findsNWidgets(3));
    });
  });

  group('a failed pull to refresh', () {
    testWidgets('shows the message and keeps the field', (tester) async {
      final repository = PagedBreedsRepository(_threeBreeds);
      await _pumpLanding(tester, repository: repository);
      expect(find.byType(BreedCard), findsNWidgets(3));

      // The gesture the grid fires, taken from the grid while it is mounted.
      final refresh = tester
          .widget<BreedGrid>(find.byType(BreedGrid))
          .onRefresh;
      repository.error = const NetworkException();
      await refresh();
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
      expect(find.byKey(LandingSearchField.fieldKey), findsOneWidget);
      expect(repository.pageRequests, hasLength(2));
    });
  });

  group('a failed next page', () {
    testWidgets('keeps the list and shows the message without a new request', (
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
      expect(repository.pageRequests, hasLength(1));

      repository.error = const NetworkException();
      await tester.dragUntilVisible(
        find.text('Breed 25'),
        find.byKey(BreedGrid.scrollKey),
        const Offset(0, -400),
      );
      await tester.pump();
      await tester.pump();

      expect(repository.pageRequests, hasLength(2));
      expect(
        find.byType(BreedCard),
        findsWidgets,
        reason: 'a failed page never empties the list',
      );
      expect(find.byType(BreedsEmptyState), findsNothing);
      expect(
        find.text(AppStrings.errorNetworkMessage),
        findsOneWidget,
        reason: 'the end of the list is not the end of the catalog',
      );

      // Scrolling is not a retry: the notice is a state, not a new request.
      await tester.drag(find.byKey(BreedGrid.scrollKey), const Offset(0, -600));
      await tester.pump();
      await tester.pump();

      expect(repository.pageRequests, hasLength(2));
    });
  });
}
