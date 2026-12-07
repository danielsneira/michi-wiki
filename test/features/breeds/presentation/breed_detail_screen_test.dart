import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_detail_info.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/molecules/app_notice_bar.dart';
import 'package:michi_wiki/shared/ui/molecules/info_row.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../fakes/fake_breeds_repository.dart';
import '../../../helpers/ui_test_helpers.dart';

/// Wide enough that the info zone stays scrollable well past 200 px.
final String _longDescription = List.filled(
  16,
  'The Siamese is one of the first distinctly recognised breeds of Asian cat.',
).join(' ');

Breed _siamese({
  String? name,
  String? origin = 'Thailand',
  int? intelligence = 5,
  int? adaptability = 4,
  String lifeSpan = '14-17',
  String? imageUrl = 'https://example.test/siamese.jpg',
}) {
  return Breed(
    id: 'breed-01',
    name: name ?? 'Siamese',
    description: _longDescription,
    temperament: 'Talkative',
    lifeSpan: lifeSpan,
    origin: origin,
    intelligence: intelligence,
    adaptability: adaptability,
    imageUrl: imageUrl,
  );
}

Breed _persian() {
  return const Breed(
    id: 'breed-02',
    name: 'Persian',
    description: 'A placid cat with a long coat.',
    temperament: 'Calm',
    lifeSpan: '12-15',
    origin: 'Iran',
    intelligence: 3,
    adaptability: 2,
    imageUrl: 'https://example.test/persian.jpg',
  );
}

Breed _bare() {
  return const Breed(
    id: 'breed-01',
    name: '',
    description: '',
    temperament: '',
    lifeSpan: '',
  );
}

/// Completes only when the test says so: the loading state stays observable.
///
/// The list read and the detail read are separate completers on purpose: the
/// detail seeds itself from the list and still asks for the breed by id.
final class _PendingRepository extends BreedsRepositoryStub {
  _PendingRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<BreedsPage> completer = Completer<BreedsPage>();
  final Completer<Breed> detail = Completer<Breed>();
  int pageCalls = 0;
  int byIdCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) {
    pageCalls++;
    return completer.future;
  }

  @override
  Future<Breed> getById(String id) {
    byIdCalls++;
    return detail.future;
  }
}

/// The list answers at once and the detail read stays in flight: the state a
/// seeded detail has to paint through.
final class _SeededPendingDetailRepository extends BreedsRepositoryStub {
  _SeededPendingDetailRepository(this.breeds);

  final List<Breed> breeds;
  final Completer<Breed> detail = Completer<Breed>();
  int pageCalls = 0;
  int byIdCalls = 0;

  @override
  List<Breed> get servedBreeds => breeds;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    return pageOf(breeds, page: page, limit: limit);
  }

  @override
  Future<Breed> getById(String id) {
    byIdCalls++;
    return detail.future;
  }
}

/// Fails every read until [failure] is cleared, which is what a retry needs:
/// the detail screen retries its own read, not the list behind it.
final class _RetryRepository extends BreedsRepositoryStub {
  _RetryRepository(this.breeds);

  final List<Breed> breeds;
  AppException? failure = const NetworkException();
  int pageCalls = 0;
  int byIdCalls = 0;

  @override
  List<Breed> get servedBreeds => breeds;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    final error = failure;
    if (error != null) throw error;
    return pageOf(breeds, page: page, limit: limit);
  }

  @override
  Future<Breed> getById(String id) async {
    byIdCalls++;
    final error = failure;
    if (error != null) throw error;
    for (final breed in breeds) {
      if (breed.id == id) return breed;
    }
    throw const ServerException(404);
  }
}

/// Mounts the detail behind a router that also declares the landing, so a
/// back action has somewhere real to go.
Future<GoRouter> _pumpDetail(
  WidgetTester tester, {
  required IBreedsRepository repository,
  String location = '/breeds/breed-01',
  Size size = const Size(400, 900),
  double textScale = 1,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: AppRoutes.breeds,
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: AppRoutes.breedDetailPattern,
        builder: (context, state) =>
            BreedDetailScreen(id: state.pathParameters['id'] ?? ''),
      ),
    ],
  );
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
        theme: AppTheme.light,
        routerConfig: router,
        builder: textScale == 1
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
      ),
    ),
  );
  await tester.pump();
  return router;
}

double _photoHeight(WidgetTester tester) =>
    tester.getSize(find.byType(AppNetworkImage)).height;

double _infoZoneHeight(WidgetTester tester) =>
    tester.getSize(find.byType(SingleChildScrollView)).height;

Offset _photoOffset(WidgetTester tester) =>
    tester.getTopLeft(find.byType(AppNetworkImage));

List<double> _rowOffsets(WidgetTester tester) => [
  for (final element in find.byType(InfoRow).evaluate())
    tester.getTopLeft(find.byWidget(element.widget)).dy,
];

/// Scrolls the info zone to its end.
Future<void> _scrollToBottom(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable))
      .position;
  // The test font is square, so one drag is not always enough.
  for (var attempt = 0; attempt < 20; attempt++) {
    final before = position.pixels;
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    if (position.pixels == before) return;
  }
}

/// Whether [finder] is painted inside the current viewport.
void _expectOnScreen(WidgetTester tester, Finder finder, double viewport) {
  final rect = tester.getRect(finder);
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.bottom, lessThanOrEqualTo(viewport));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('layout', () {
    testWidgets('the bar shows the back arrow and the breed name', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BackButton), findsOneWidget);
      // The bar title and the `Nombre Raza` row both carry the name.
      expect(find.text('Siamese'), findsNWidgets(2));
    });

    testWidgets('the photo is 360 in a 900 logical height viewport', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
        size: const Size(400, 900),
      );
      await tester.pumpAndSettle();

      expect(_photoHeight(tester), 360);
      expect(_photoHeight(tester), isNot(450));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the photo is 200 in a 500 logical height landscape', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
        size: const Size(900, 500),
      );
      await tester.pumpAndSettle();

      expect(_photoHeight(tester), 200);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tight height keeps a 200 info zone and shrinks the photo', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
        size: const Size(400, 400),
      );
      await tester.pumpAndSettle();

      expect(
        _infoZoneHeight(tester),
        greaterThanOrEqualTo(AppSpacing.detailInfoMin),
      );
      expect(_photoHeight(tester), lessThan(200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dragging the body leaves the photo in place', (tester) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();

      final photoBefore = _photoOffset(tester);
      final rowBefore = tester.getTopLeft(find.byType(InfoRow).first);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      expect(_photoOffset(tester), photoBefore);
      final rowAfter = tester.getTopLeft(find.byType(InfoRow).first);
      expect(rowAfter, isNot(rowBefore));
      expect(rowAfter.dy, lessThan(rowBefore.dy));
    });

    testWidgets('a breed without a photo keeps the box and draws the '
        'placeholder', (tester) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese(imageUrl: null)]),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AppNetworkImage.placeholderKey), findsOneWidget);
      expect(_photoHeight(tester), 360);
      expect(tester.takeException(), isNull);
    });

    testWidgets('landscape blows no flex and scrolling reaches the last row', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
        size: const Size(900, 500),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _scrollToBottom(tester);
      _expectOnScreen(tester, find.text(AppStrings.lifeSpanLabel), 500);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a 1.5 text scale blows nothing and the photo does not grow', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
        textScale: 1.5,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_photoHeight(tester), 360);

      await _scrollToBottom(tester);
      _expectOnScreen(tester, find.text(AppStrings.lifeSpanLabel), 900);
      expect(tester.takeException(), isNull);
    });

    testWidgets('landscape with a 1.5 text scale keeps the 200 info zone', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
        size: const Size(900, 500),
        textScale: 1.5,
      );
      await tester.pumpAndSettle();

      expect(
        _infoZoneHeight(tester),
        greaterThanOrEqualTo(AppSpacing.detailInfoMin),
      );
      expect(tester.takeException(), isNull);

      await _scrollToBottom(tester);
      _expectOnScreen(tester, find.text(AppStrings.lifeSpanLabel), 500);
      expect(tester.takeException(), isNull);
    });
  });

  group('data', () {
    testWidgets('the body shows the full description', (tester) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();

      expect(find.text(_longDescription), findsOneWidget);
      final description = tester.widget<Text>(find.text(_longDescription));
      expect(description.maxLines, isNull);
    });

    testWidgets('the five rows show the detail labels and the values', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(InfoRow), findsNWidgets(5));
      expect(find.text(AppStrings.nameLabel), findsOneWidget);
      expect(find.text(AppStrings.detailCountryLabel), findsOneWidget);
      expect(find.text(AppStrings.intelligenceLabel), findsOneWidget);
      expect(find.text(AppStrings.adaptabilityLabel), findsOneWidget);
      expect(find.text(AppStrings.lifeSpanLabel), findsOneWidget);

      // The detail uses its own country label, not the card's one.
      expect(find.text(AppStrings.originLabel), findsNothing);
      expect(find.text('Thailand'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('14-17'), findsOneWidget);
    });

    testWidgets('the life span shows the raw text', (tester) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese(lifeSpan: '1')]),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.lifeSpanLabel), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('null intelligence and adaptability draw no row and no label', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(
          breeds: [_siamese(intelligence: null, adaptability: null)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(InfoRow), findsNWidgets(3));
      expect(find.text(AppStrings.nameLabel), findsOneWidget);
      expect(find.text(AppStrings.detailCountryLabel), findsOneWidget);
      expect(find.text(AppStrings.lifeSpanLabel), findsOneWidget);
      expect(find.text(AppStrings.intelligenceLabel), findsNothing);
      expect(find.text(AppStrings.adaptabilityLabel), findsNothing);
      expect(find.textContaining('—'), findsNothing);
    });

    testWidgets('a null origin draws no country row', (tester) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese(origin: null)]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(InfoRow), findsNWidgets(4));
      expect(find.text(AppStrings.detailCountryLabel), findsNothing);
      expect(find.textContaining('—'), findsNothing);
    });

    testWidgets('an all empty breed draws zero rows and no filler', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_bare()]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(InfoRow), findsNothing);
      expect(find.textContaining('—'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(BreedDetailInfo),
          matching: find.byType(Text),
        ),
        findsNothing,
        reason: 'no description, no separator and no row survives',
      );
      for (final label in const [
        AppStrings.nameLabel,
        AppStrings.detailCountryLabel,
        AppStrings.intelligenceLabel,
        AppStrings.adaptabilityLabel,
        AppStrings.lifeSpanLabel,
      ]) {
        expect(find.text(label), findsNothing, reason: 'no $label row');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty description draws no block and no separator', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(
          breeds: [
            const Breed(
              id: 'breed-01',
              name: 'Siamese',
              description: '',
              temperament: 'Talkative',
              lifeSpan: '14-17',
              origin: 'Thailand',
              intelligence: 5,
              adaptability: 4,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(''), findsNothing);
      expect(find.byType(InfoRow), findsNWidgets(5));
    });
  });

  group('loading resolution', () {
    testWidgets('entering, leaving and entering another breed fetches once', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: [_siamese(), _persian()]);
      await _pumpDetail(
        tester,
        repository: repository,
        location: AppRoutes.breeds,
      );
      await tester.pumpAndSettle();
      expect(repository.pageCalls, 1);

      await tester.tap(find.text('Siamese'));
      await tester.pumpAndSettle();
      expect(find.text('Siamese'), findsNWidgets(2));
      expect(repository.pageCalls, 1);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(LandingScreen), findsOneWidget);

      await tester.tap(find.text('Persian'));
      await tester.pumpAndSettle();
      expect(find.text('Persian'), findsNWidgets(2));
      expect(repository.pageCalls, 1);
    });

    testWidgets('a deep link before the list loads resolves the breed', (
      tester,
    ) async {
      final repository = _PendingRepository([_siamese()]);
      await _pumpDetail(
        tester,
        repository: repository,
        location: AppRoutes.breedDetail('breed-01'),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(repository.pageCalls, 1, reason: 'the detail seeds from the list');
      expect(repository.byIdCalls, 1, reason: 'and confirms with the endpoint');

      repository.completer.complete(pageOf(repository.breeds));
      repository.detail.complete(_siamese());
      await tester.pumpAndSettle();

      expect(find.text('Siamese'), findsNWidgets(2));
      expect(repository.pageCalls, 1, reason: 'no second list read');
    });

    testWidgets('an unknown id shows the not-found state without fetching', (
      tester,
    ) async {
      final repository = FakeBreedsRepository(breeds: [_siamese()]);
      await _pumpDetail(
        tester,
        repository: repository,
        location: AppRoutes.breedDetail('nope'),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.notFoundMessage), findsOneWidget);
      expect(find.text(AppStrings.backActionLabel), findsOneWidget);
      expect(repository.pageCalls, 1);

      await tester.tap(find.text(AppStrings.backActionLabel));
      await tester.pumpAndSettle();

      expect(find.byType(LandingScreen), findsOneWidget);
      expect(repository.pageCalls, 1);
    });

    testWidgets('a failed detail shows the error view, offers a way back and '
        'retries that read', (tester) async {
      final repository = _RetryRepository([_siamese()]);
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
      expect(find.text(AppStrings.backActionLabel), findsOneWidget);
      expect(repository.pageCalls, 1);
      expect(repository.byIdCalls, 1);

      repository.failure = null;
      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(
        repository.byIdCalls,
        2,
        reason: 'the retry re-runs the detail read, once',
      );
      expect(
        repository.pageCalls,
        1,
        reason: 'the list behind the detail is not re-read',
      );
      expect(find.text(AppStrings.errorNetworkMessage), findsNothing);
      expect(find.text('Siamese'), findsNWidgets(2));
    });
  });

  group('seeded detail', () {
    testWidgets('the list record paints while the detail read is in flight', (
      tester,
    ) async {
      final repository = _SeededPendingDetailRepository([_siamese()]);
      await _pumpDetail(tester, repository: repository);
      await tester.pump();

      expect(
        repository.byIdCalls,
        1,
        reason: 'the endpoint confirms the seed, it does not replace the wait',
      );
      expect(
        find.byType(CircularProgressIndicator),
        findsNothing,
        reason: 'a seeded detail never shows a full screen spinner',
      );
      expect(find.text('Siamese'), findsNWidgets(2));
      expect(find.text(_longDescription), findsOneWidget);
      expect(tester.takeException(), isNull);

      repository.detail.complete(
        const Breed(
          id: 'breed-01',
          name: 'Siamese',
          description: 'Confirmed by the endpoint.',
          temperament: 'Talkative',
          lifeSpan: '14-17',
          origin: 'Thailand',
          intelligence: 5,
          adaptability: 4,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Confirmed by the endpoint.'), findsOneWidget);
      expect(repository.byIdCalls, 1);
    });

    testWidgets('a failed detail read keeps the seed and shows the notice', (
      tester,
    ) async {
      final repository = PagedBreedsRepository([
        _siamese(),
      ], byIdError: const NetworkException());
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      // What the user tapped is still on screen: the failed refresh never takes
      // the breed away, and the full error view is not a replacement for it.
      expect(find.text('Siamese'), findsNWidgets(2));
      expect(find.text(_longDescription), findsOneWidget);
      expect(find.byType(InfoRow), findsNWidgets(5));

      expect(
        find.text(AppStrings.errorNetworkMessage),
        findsOneWidget,
        reason: 'a silent failure reads as a detail that simply did not load',
      );
      expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
      expect(
        repository.byIdCalls,
        1,
        reason: 'the failure is retried by the user, never on its own',
      );
    });

    testWidgets('a 404 with a seed keeps the record and shows no notice', (
      tester,
    ) async {
      final repository = PagedBreedsRepository([
        _siamese(),
      ], byIdError: const ServerException(404));
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      // A breed the server no longer knows is not a connection problem, and its
      // retry cannot change the answer: the record stays as it was.
      expect(find.text('Siamese'), findsNWidgets(2));
      expect(find.text(_longDescription), findsOneWidget);
      expect(find.byType(AppNoticeBar), findsNothing);
      expect(find.text(AppStrings.notFoundMessage), findsNothing);
      expect(repository.byIdCalls, 1);
    });

    testWidgets('a successful detail read shows no notice', (tester) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppNoticeBar), findsNothing);
      expect(find.text(AppStrings.errorNetworkMessage), findsNothing);
      expect(find.text(AppStrings.retryActionLabel), findsNothing);
    });

    testWidgets('the notice retry re-reads the id and removes the notice', (
      tester,
    ) async {
      final repository = PagedBreedsRepository([
        _siamese(),
      ], byIdError: const NetworkException());
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);

      repository.byIdError = null;
      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pumpAndSettle();

      expect(repository.byIdCalls, 2);
      expect(
        repository.pageRequests,
        hasLength(1),
        reason: 'the notice retries the detail read, not the list behind it',
      );
      expect(find.byType(AppNoticeBar), findsNothing);
      expect(find.text(AppStrings.errorNetworkMessage), findsNothing);
      expect(find.text('Siamese'), findsNWidgets(2));
    });

    testWidgets('the notice shows the 429 window and retries nothing while it '
        'runs', (tester) async {
      final repository = PagedBreedsRepository([
        _siamese(),
      ], byIdError: const ServerException(ApiConstants.rateLimitStatus));
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      expect(
        find.text(
          AppStrings.rateLimitMessage(AppDurations.rateLimitCooldown.inSeconds),
        ),
        findsOneWidget,
      );
      expect(find.text('Siamese'), findsNWidgets(2));

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pump();
      expect(
        repository.byIdCalls,
        1,
        reason: 'a tap during the penalty spends no request',
      );

      // The cooldown owns a periodic timer: run it out before the test ends.
      await tester.pump(AppDurations.rateLimitCooldown);
      await tester.pump();
    });

    testWidgets('the notice neither hides nor moves the breed data', (
      tester,
    ) async {
      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();
      final photo = _photoOffset(tester);
      final rows = _rowOffsets(tester);
      expect(rows, hasLength(5));

      await _pumpDetail(
        tester,
        repository: PagedBreedsRepository([
          _siamese(),
        ], byIdError: const NetworkException()),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.errorNetworkMessage), findsOneWidget);
      expect(_photoOffset(tester), photo, reason: 'the photo did not move');
      expect(
        _rowOffsets(tester),
        rows,
        reason: 'the notice is added around the data, it does not push it',
      );
      expect(find.byType(InfoRow), findsNWidgets(5));
    });
  });

  group('accessibility', () {
    testWidgets('the bar announces the breed name as a heading', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(
          find.descendant(
            of: find.byType(AppTopBar),
            matching: find.text('Siamese'),
          ),
        ),
        isSemantics(label: 'Siamese', isHeader: true),
      );

      semantics.dispose();
    });

    testWidgets('the photo carries a descriptive label', (tester) async {
      final semantics = tester.ensureSemantics();

      await _pumpDetail(
        tester,
        repository: FakeBreedsRepository(breeds: [_siamese()]),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.byType(AppNetworkImage)),
        isSemantics(
          label: AppStrings.photoSemanticsLabel('Siamese'),
          isImage: true,
        ),
      );

      semantics.dispose();
    });
    testWidgets('a breed without a photo announces no image', (tester) async {
      final semantics = tester.ensureSemantics();

      for (final url in <String?>[null, '']) {
        await _pumpDetail(
          tester,
          repository: FakeBreedsRepository(breeds: [_siamese(imageUrl: url)]),
        );
        await tester.pumpAndSettle();

        // Nothing to describe: a label here announces a photo that is not on
        // the screen, which is 41 of the 107 real breeds.
        expect(
          find.bySemanticsLabel(AppStrings.photoSemanticsLabel('Siamese')),
          findsNothing,
          reason: 'no photo label for imageUrl <$url>',
        );
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape('Foto de la raza'))),
          findsNothing,
          reason: 'no photo label at all for imageUrl <$url>',
        );
        // The placeholder itself is excluded from the tree.
        expect(
          tester
              .renderObject(find.byKey(AppNetworkImage.placeholderKey))
              .debugSemantics,
          isNull,
          reason: 'the placeholder is not announced for imageUrl <$url>',
        );
      }

      semantics.dispose();
    });
  });
}
