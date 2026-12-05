import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/navigation/app_router_provider.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/splash/presentation/splash_screen.dart';

import 'test_app.dart';

/// Deliberately absent from the route table.
const String unknownLocation = '/definitely-not-a-route';

void main() {
  testWidgets('the router starts on the splash screen', (tester) async {
    await pumpMichiWikiApp(tester);

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(LandingScreen), findsNothing);
  });

  testWidgets('/breeds mounts the landing screen', (tester) async {
    final container = await pumpMichiWikiApp(tester);

    container.read(appRouterProvider).go(AppRoutes.breeds);
    await tester.pumpAndSettle();

    expect(find.byType(LandingScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('/breeds/:id hands the path parameter to the detail screen', (
    tester,
  ) async {
    final container = await pumpMichiWikiApp(tester);

    container.read(appRouterProvider).go(AppRoutes.breedDetail('abc'));
    await tester.pumpAndSettle();

    final detail = tester.widget<BreedDetailScreen>(
      find.byType(BreedDetailScreen),
    );
    expect(detail.id, 'abc');
    expect(find.text(AppStrings.notFoundMessage), findsOneWidget);
    expect(find.text(AppStrings.backActionLabel), findsOneWidget);
  });

  testWidgets('an unknown location falls into the not-found view', (
    tester,
  ) async {
    final container = await pumpMichiWikiApp(tester);

    container.read(appRouterProvider).go(unknownLocation);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.notFoundMessage), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(LandingScreen), findsNothing);
  });
}
