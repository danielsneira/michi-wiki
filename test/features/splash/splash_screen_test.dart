import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/navigation/app_router_provider.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/splash/presentation/splash_screen.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../core/navigation/test_app.dart';
import '../../fakes/fake_breeds_repository.dart';

/// The illustration this screen must render, verified as an asset and not
/// only as text.
const String splashLogoAsset = 'assets/images/gato-splash.png';

/// The wordmark entrance wrapper the screen animates.
const Key splashTitleEntranceKey = Key('splash-title-entrance');

/// The illustration entrance wrapper the screen animates.
const Key splashLogoEntranceKey = Key('splash-logo-entrance');

/// The fade the screen applies to [key], read from the live animation.
Animation<double> _opacityOf(WidgetTester tester, Key key) => tester
    .widget<FadeTransition>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(FadeTransition),
      ),
    )
    .opacity;

/// The scale the screen applies to [key], read from the live animation.
Animation<double> _scaleOf(WidgetTester tester, Key key) => tester
    .widget<ScaleTransition>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(ScaleTransition),
      ),
    )
    .scale;

/// Advances past the navigation timer and settles the route transition, so no
/// timer or frame outlives the test.
Future<void> _drainSplash(WidgetTester tester) async {
  await tester.pump(AppDurations.splash);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('the splash shows the title and the logo asset', (tester) async {
    await pumpMichiWikiApp(tester);

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Michi Wiki'), findsOneWidget);
    expect(find.text(AppStrings.appTitle), findsOneWidget);

    final logo = tester.widget<Image>(find.byKey(const Key('splash-logo')));
    expect(logo.image, isA<AssetImage>());
    expect((logo.image as AssetImage).assetName, splashLogoAsset);
    expect(logo.fit, BoxFit.contain);
  });

  testWidgets('the screen reader reads Michi Wiki and skips the illustration', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpMichiWikiApp(tester);

    expect(find.bySemanticsLabel('Michi Wiki'), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.appTitle), findsOneWidget);
    expect(
      tester
          .widget<Image>(find.byKey(const Key('splash-logo')))
          .excludeFromSemantics,
      isTrue,
      reason: 'the illustration is decorative: it adds no label to read',
    );

    semantics.dispose();
  });

  testWidgets('the wordmark still fits a narrow phone at double text scale', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpMichiWikiApp(tester);

    expect(find.text('Michi Wiki'), findsOneWidget);
    expect(
      tester.takeException(),
      isNull,
      reason: 'the longer product name overflows no edge at 320 px and 2x',
    );

    await _drainSplash(tester);
  });

  testWidgets('the splash stays until the duration elapses, then lands', (
    tester,
  ) async {
    await pumpMichiWikiApp(tester);

    await tester.pump(AppDurations.splash - const Duration(milliseconds: 100));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(LandingScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.byType(LandingScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('the splash makes no request before it leaves the screen', (
    tester,
  ) async {
    final repository = FakeBreedsRepository();
    await pumpMichiWikiApp(tester, breedsRepository: repository);

    expect(
      repository.pageCalls,
      0,
      reason: 'the very first frame, while the entrance starts, is offline too',
    );

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(repository.pageCalls, 0);

    // Drain the navigation timer so no timer outlives the test.
    await tester.pump(AppDurations.splash);
    await tester.pumpAndSettle();
  });

  testWidgets('unmounting the splash before the timer neither navigates nor '
      'throws', (tester) async {
    final container = await pumpMichiWikiApp(tester);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());

    expect(tester.takeException(), isNull);
    expect(
      container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      AppRoutes.splash,
    );
    // No further pump on purpose: a timer left alive after dispose fails this
    // test at teardown.
  });

  testWidgets('the entrance animation runs by default and settles inside the '
      'splash time', (tester) async {
    await pumpMichiWikiApp(tester);

    expect(
      _opacityOf(tester, splashTitleEntranceKey).value,
      lessThan(1),
      reason: 'the wordmark starts transparent',
    );
    expect(_scaleOf(tester, splashTitleEntranceKey).value, lessThan(1));
    expect(
      _opacityOf(tester, splashLogoEntranceKey).value,
      lessThan(1),
      reason: 'the illustration starts transparent as well',
    );

    await tester.pump(AppDurations.splashEntrance);

    expect(
      _opacityOf(tester, splashTitleEntranceKey).value,
      moreOrLessEquals(1),
    );
    expect(_scaleOf(tester, splashTitleEntranceKey).value, moreOrLessEquals(1));
    expect(
      _opacityOf(tester, splashLogoEntranceKey).value,
      moreOrLessEquals(1),
    );
    expect(_scaleOf(tester, splashLogoEntranceKey).value, moreOrLessEquals(1));
    expect(
      find.byType(SplashScreen),
      findsOneWidget,
      reason: 'the entrance is shorter than the splash: it never delays it',
    );

    await _drainSplash(tester);
  });

  testWidgets('reduced motion paints the final state on the first frame', (
    tester,
  ) async {
    await pumpMichiWikiApp(tester, disableAnimations: true);

    expect(
      _opacityOf(tester, splashTitleEntranceKey).value,
      moreOrLessEquals(1),
    );
    expect(_scaleOf(tester, splashTitleEntranceKey).value, moreOrLessEquals(1));
    expect(
      _opacityOf(tester, splashLogoEntranceKey).value,
      moreOrLessEquals(1),
    );
    expect(_scaleOf(tester, splashLogoEntranceKey).value, moreOrLessEquals(1));
    expect(
      tester.binding.transientCallbackCount,
      0,
      reason: 'reduced motion leaves no ticker running',
    );

    await _drainSplash(tester);
  });

  testWidgets('reduced motion keeps the hand-over at the splash duration', (
    tester,
  ) async {
    await pumpMichiWikiApp(tester, disableAnimations: true);

    await tester.pump(AppDurations.splash - const Duration(milliseconds: 100));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(LandingScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.byType(LandingScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('unmounting the splash mid-animation neither navigates nor '
      'throws', (tester) async {
    final container = await pumpMichiWikiApp(tester);

    await tester.pump(const Duration(milliseconds: 100));
    expect(
      _opacityOf(tester, splashTitleEntranceKey).value,
      lessThan(1),
      reason: 'the screen is unmounted while the entrance is still running',
    );

    await tester.pumpWidget(const SizedBox.shrink());

    expect(tester.takeException(), isNull);
    expect(
      tester.binding.transientCallbackCount,
      0,
      reason: 'dispose frees the controller, so no ticker survives the unmount',
    );
    expect(
      container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      AppRoutes.splash,
    );
    // No further pump on purpose: a timer left alive after dispose fails this
    // test at teardown.
  });

  testWidgets('the splash navigation replaces the splash instead of stacking', (
    tester,
  ) async {
    final container = await pumpMichiWikiApp(tester);

    await tester.pump(AppDurations.splash);
    await tester.pumpAndSettle();

    expect(find.byType(LandingScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(container.read(appRouterProvider).canPop(), isFalse);
  });
}
