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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('the splash shows the title and the logo asset', (tester) async {
    await pumpMichiWikiApp(tester);

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text(AppStrings.appTitle), findsOneWidget);

    final logo = tester.widget<Image>(find.byKey(const Key('splash-logo')));
    expect(logo.image, isA<AssetImage>());
    expect((logo.image as AssetImage).assetName, splashLogoAsset);
    expect(logo.fit, BoxFit.contain);
  });

  testWidgets('the screen reader reads Catbreeds and skips the illustration', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpMichiWikiApp(tester);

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

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(repository.fetchCalls, 0);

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
