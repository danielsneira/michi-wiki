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
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_error_state.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

import '../../../fakes/fake_breeds_repository.dart';
import '../../../helpers/ui_test_helpers.dart';

/// Always answers `429`, the free plan's rate limit response — the list read
/// and the detail read alike, because both spend a request.
final class _RateLimitedRepository extends BreedsRepositoryStub {
  int pageCalls = 0;
  int byIdCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    throw const ServerException(ApiConstants.rateLimitStatus);
  }

  @override
  Future<Breed> getById(String id) async {
    byIdCalls++;
    throw const ServerException(ApiConstants.rateLimitStatus);
  }
}

/// Mounts the real router and theme over a scope the test owns.
Future<GoRouter> _pumpRateLimit(
  WidgetTester tester, {
  required IBreedsRepository repository,
  String location = AppRoutes.breeds,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 900);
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
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump();
  return router;
}

/// One or more seconds of cooldown, with the frame the counter rebuild paints.
Future<void> _tick(WidgetTester tester, [int seconds = 1]) async {
  await tester.pump(Duration(seconds: seconds));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('a 429 on the landing disables Retry for 60 seconds', (
    tester,
  ) async {
    final repository = _RateLimitedRepository();
    await _pumpRateLimit(tester, repository: repository);

    expect(find.text(AppStrings.rateLimitMessage(60)), findsOneWidget);
    expect(find.text(AppStrings.retryActionLabel), findsOneWidget);
    expect(repository.pageCalls, 1);

    // No automatic retry: the counter runs and nothing is fetched.
    await _tick(tester);
    expect(find.text(AppStrings.rateLimitMessage(59)), findsOneWidget);
    expect(repository.pageCalls, 1);

    // Tapping while the counter is above zero is a no-op.
    await tester.tap(find.text(AppStrings.retryActionLabel));
    await tester.pump();
    expect(repository.pageCalls, 1);

    // The number falls to zero, one second at a time.
    await _tick(tester, 58);
    expect(find.text(AppStrings.rateLimitMessage(1)), findsOneWidget);
    expect(repository.pageCalls, 1);

    await _tick(tester);
    expect(find.text(AppStrings.rateLimitMessage(0)), findsOneWidget);
    // Reaching zero enables the action; it does not fire it.
    expect(repository.pageCalls, 1);

    await tester.tap(find.text(AppStrings.retryActionLabel));
    // Loading, then the new failure, then the frame that shows its counter.
    await tester.pump();
    await tester.pump();
    await tester.pump();

    // One request per user action, and a fresh cooldown for the new failure.
    expect(repository.pageCalls, 2);
    expect(find.text(AppStrings.rateLimitMessage(60)), findsOneWidget);
  });

  testWidgets(
    'a 429 on the detail keeps Retry disabled and offers a way back',
    (tester) async {
      final repository = _RateLimitedRepository();
      await _pumpRateLimit(
        tester,
        repository: repository,
        location: AppRoutes.breedDetail('breed-01'),
      );

      expect(find.text(AppStrings.rateLimitMessage(60)), findsOneWidget);
      expect(find.text(AppStrings.backActionLabel), findsOneWidget);
      expect(repository.pageCalls, 1);
      expect(repository.byIdCalls, 1);

      await tester.tap(find.text(AppStrings.retryActionLabel));
      await tester.pump();
      expect(repository.pageCalls, 1);
      expect(repository.byIdCalls, 1);

      await _tick(tester);
      expect(find.text(AppStrings.rateLimitMessage(59)), findsOneWidget);

      await tester.tap(find.text(AppStrings.backActionLabel));
      // The route transition has to finish before the detail leaves the tree.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(LandingScreen), findsOneWidget);
      expect(find.byType(BreedDetailScreen), findsNothing);
      // The back action navigates; it never refetches on its own.
      expect(repository.pageCalls, 1);
      expect(repository.byIdCalls, 1);
    },
  );

  testWidgets(
    'the first painted frame of a 429 already shows the full window',
    (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;

      // A single frame: the post frame callback that starts the counter has not
      // run yet, so this is what the user sees before anything else.
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: BreedsErrorState(
                error: ServerException(ApiConstants.rateLimitStatus),
              ),
            ),
          ),
        ),
      );

      expect(
        find.text(AppStrings.rateLimitMessage(60)),
        findsOneWidget,
        reason: 'the first frame never shows a 0 second window',
      );
      final retry = tester.widget<TextButton>(
        find.widgetWithText(TextButton, AppStrings.retryActionLabel),
      );
      expect(retry.onPressed, isNull, reason: 'the retry is disabled already');

      // The live counter takes over at the same number: 60, then 59.
      await tester.pump();
      expect(find.text(AppStrings.rateLimitMessage(60)), findsOneWidget);

      await _tick(tester);
      expect(find.text(AppStrings.rateLimitMessage(59)), findsOneWidget);
    },
  );
}
