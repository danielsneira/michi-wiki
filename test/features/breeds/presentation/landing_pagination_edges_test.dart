import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_router.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/landing_search_field.dart';
import 'package:michi_wiki/shared/ui/atoms/breed_card_skeleton.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';
import '../../../helpers/ui_test_helpers.dart';

Breed _breed(
  int index, {
  String? name,
  String? origin = 'Egypt',
  int? intelligence = 5,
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
    imageUrl: 'https://example.test/cat.jpg',
  );
}

List<Breed> _breeds(int count) => [
  for (var index = 1; index <= count; index++) _breed(index),
];

/// The endpoints `/breeds` paginates like the measured contract and records
/// every read: which `page` left, which `q` left, and which read is still in
/// flight.
///
/// It can fail a read with a given [AppException] and hold every page after the
/// first in a [Completer], which is what makes the edge cases of the scroll
/// trigger observable: the page in flight, the late page that a search has to
/// drop, and the failure that must not empty the list.
final class _PagedRepository extends BreedsRepositoryStub {
  _PagedRepository({required this.breeds, List<Breed>? searchResults})
    : searchResults = searchResults ?? breeds;

  final List<Breed> breeds;
  final List<Breed> searchResults;

  /// Pages the catalog was asked for, in order.
  final List<int> pages = <int>[];

  /// Queries the search was asked for, in order.
  final List<String> queries = <String>[];

  /// Fails every read while set. Mutable on purpose: a test fails the page
  /// after the one that already succeeded.
  AppException? error;

  /// Keeps every page after the first in flight until [pending] completes.
  bool holdNextPage = false;

  /// The page in flight, once [holdNextPage] held one.
  Completer<BreedsPage>? pending;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pages.add(page);
    final failure = error;
    if (failure != null) throw failure;
    if (page > 0 && holdNextPage) {
      final completer = Completer<BreedsPage>();
      pending = completer;
      return await completer.future;
    }
    return _slice(breeds, page: page, limit: limit, withCount: true);
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    queries.add(query);
    final needle = query.toLowerCase();
    return _slice(
      [
        for (final breed in searchResults)
          if (breed.name.toLowerCase().contains(needle)) breed,
      ],
      page: page,
      limit: limit,
      withCount: false,
    );
  }

  /// One page of [all]. The search carries no `pagination-count` because the
  /// endpoint sends none (measured).
  BreedsPage _slice(
    List<Breed> all, {
    required int page,
    required int limit,
    required bool withCount,
  }) {
    final start = page * limit;
    return BreedsPage(
      items: start >= all.length
          ? const <Breed>[]
          : all.sublist(
              start,
              start + limit > all.length ? all.length : start + limit,
            ),
      page: page,
      limit: limit,
      totalCount: withCount ? all.length : null,
    );
  }
}

/// A late page of the catalog, shaped as the endpoint answers it.
BreedsPage _latePage() => BreedsPage(
  items: [for (var index = 26; index <= 30; index++) _breed(index)],
  page: 1,
  limit: ApiConstants.breedsPageSize,
  totalCount: 30,
);

/// Mounts the real router and theme over a scope the test owns, so a case can
/// read a provider the screen is watching (the cooldown) without a second
/// source of truth.
Future<ProviderContainer> _pumpLanding(
  WidgetTester tester, {
  required IBreedsRepository repository,
  Size size = const Size(400, 800),
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      breedsRepositoryProvider.overrideWithValue(repository),
      networkImageFactoryProvider.overrideWithValue(
        FakeNetworkImageFactory().call,
      ),
    ],
  );

  final router = createAppRouter();
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  router.go(AppRoutes.breeds);
  await tester.pumpAndSettle();
  return container;
}

/// Scrolls until [target] is visible, without waiting for a held page.
Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.dragUntilVisible(
    target,
    find.byKey(BreedGrid.scrollKey),
    const Offset(0, -400),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('a 429 on the next page keeps the list and opens the cooldown', (
    tester,
  ) async {
    final repository = _PagedRepository(breeds: _breeds(30));
    final container = await _pumpLanding(tester, repository: repository);
    expect(repository.pages, [0]);

    repository.error = const ServerException(rateLimitStatusCode);
    await _scrollTo(tester, find.text('Breed 25'));
    await tester.pump();

    expect(repository.pages, [0, 1]);
    expect(
      find.text('Breed 25'),
      findsOneWidget,
      reason: 'a failed page never empties the list',
    );
    expect(
      container.read(rateLimitCooldownProvider),
      greaterThan(0),
      reason: 'the 429 opens the shared cooldown from the pagination too',
    );

    // Sitting at the end of a failed list must not hammer the endpoint.
    await tester.drag(find.byKey(BreedGrid.scrollKey), const Offset(0, -600));
    await tester.pump();
    await tester.pump();
    expect(
      repository.pages,
      [0, 1],
      reason: 'scrolling is not a retry, whatever the cooldown says',
    );

    // The cooldown owns a periodic timer: run it out before the test ends.
    await tester.pump(AppDurations.rateLimitCooldown);
    await tester.pump();
    expect(container.read(rateLimitCooldownProvider), 0);
  });

  testWidgets('leaving the screen right after the scroll throws nothing', (
    tester,
  ) async {
    final repository = _PagedRepository(breeds: _breeds(30))
      ..holdNextPage = true;
    await _pumpLanding(tester, repository: repository);

    await _scrollTo(tester, find.text('Breed 25'));
    expect(repository.pages, [0, 1]);
    final pending = repository.pending;
    expect(pending, isNotNull);

    // The page lands after the screen is gone: the frame callback must not
    // touch a state that no longer has a widget.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);

    pending!.complete(_latePage());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a search while page one is held drops the late page', (
    tester,
  ) async {
    final repository = _PagedRepository(
      breeds: _breeds(30),
      searchResults: [
        _breed(31, name: 'Siamese One'),
        _breed(32, name: 'Siamese Two'),
      ],
    )..holdNextPage = true;
    await _pumpLanding(tester, repository: repository);

    await _scrollTo(tester, find.text('Breed 25'));
    expect(repository.pages, [0, 1]);
    final pending = repository.pending!;

    await tester.enterText(find.byKey(LandingSearchField.fieldKey), 'Siamese');
    await tester.pump(
      AppDurations.searchDebounce + const Duration(milliseconds: 1),
    );
    await tester.pump();
    await tester.pump();

    expect(repository.queries, contains('Siamese'));
    expect(find.byType(BreedCard), findsNWidgets(2));

    // The page belongs to the list the user is no longer looking at.
    pending.complete(_latePage());
    await tester.pumpAndSettle();

    expect(find.byType(BreedCard), findsNWidgets(2));
    expect(find.text('Breed 26'), findsNothing);
    expect(find.text('Siamese One'), findsOneWidget);
  });

  testWidgets('the page in flight paints three skeletons and no spinner', (
    tester,
  ) async {
    final repository = _PagedRepository(breeds: _breeds(30))
      ..holdNextPage = true;
    await _pumpLanding(tester, repository: repository);

    await _scrollTo(tester, find.text('Breed 25'));

    expect(repository.pages, [0, 1]);
    expect(find.byType(BreedCardSkeleton), findsNWidgets(3));
    expect(find.byType(CircularProgressIndicator), findsNothing);

    repository.pending!.complete(_latePage());
    await tester.pumpAndSettle();
    expect(find.byType(BreedCardSkeleton), findsNothing);
  });

  test(
    'portrait columns follow the width and landscape never drops to one',
    () {
      for (final width in const <double>[320, 390, 568, 852, 1024, 1200]) {
        final portrait = AppSpacing.listColumns(
          logicalWidth: width,
          orientation: Orientation.portrait,
        );
        final landscape = AppSpacing.listColumns(
          logicalWidth: width,
          orientation: Orientation.landscape,
        );

        expect(portrait, AppSpacing.columnsForWidth(width));
        expect(landscape, greaterThanOrEqualTo(portrait));
        expect(landscape, greaterThanOrEqualTo(2));
      }

      expect(
        AppSpacing.listColumns(
          logicalWidth: 1200,
          orientation: Orientation.landscape,
        ),
        3,
      );
    },
  );
}
