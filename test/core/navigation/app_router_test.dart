import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/navigation/app_router_provider.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';
import 'package:michi_wiki/features/breeds/presentation/breed_detail_screen.dart';
import 'package:michi_wiki/features/breeds/presentation/landing_screen.dart';
import 'package:michi_wiki/features/splash/presentation/splash_screen.dart';

import '../../fakes/fake_breeds_repository.dart';
import 'test_app.dart';

/// Deliberately absent from the route table.
const String unknownLocation = '/definitely-not-a-route';

/// The only breed the repository answers: the detail resolves it by id.
const Breed siamese = Breed(
  id: 'breed-01',
  name: 'Siamese',
  description: 'A talkative cat.',
  temperament: 'Talkative',
  lifeSpan: '14-17',
  origin: 'Thailand',
  intelligence: 5,
  adaptability: 4,
);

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
  });

  testWidgets('a loaded id that does not exist shows the not-found state', (
    tester,
  ) async {
    final container = await pumpMichiWikiApp(tester);

    container.read(appRouterProvider).go(AppRoutes.breedDetail('abc'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.notFoundMessage), findsOneWidget);
    expect(find.text(AppStrings.backActionLabel), findsOneWidget);
  });

  testWidgets('the not-found back action returns to the landing', (
    tester,
  ) async {
    final container = await pumpMichiWikiApp(tester);

    container.read(appRouterProvider).go(AppRoutes.breedDetail('abc'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.backActionLabel));
    await tester.pumpAndSettle();

    expect(find.byType(LandingScreen), findsOneWidget);
    expect(find.byType(BreedDetailScreen), findsNothing);
  });

  testWidgets('an existing id shows the breed name in the bar', (tester) async {
    final container = await pumpMichiWikiApp(
      tester,
      breedsRepository: FakeBreedsRepository(breeds: const [siamese]),
    );

    container.read(appRouterProvider).go(AppRoutes.breedDetail(siamese.id));
    await tester.pumpAndSettle();

    // The bar title and the `Nombre Raza` row both show the name.
    expect(find.text(siamese.name), findsNWidgets(2));
    expect(find.text(AppStrings.notFoundMessage), findsNothing);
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
