import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:michi_wiki/app.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';

/// Mounts the real app (real router, real theme) over a container the test owns.
///
/// The returned container reads the same `appRouterProvider` instance the
/// widget tree watches, so location assertions observe the app's own router.
Future<ProviderContainer> pumpMichiWikiApp(
  WidgetTester tester, {
  IBreedsRepository? breedsRepository,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final container = ProviderContainer(
    overrides: [
      if (breedsRepository != null)
        breedsRepositoryProvider.overrideWithValue(breedsRepository),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MichiWikiApp(),
    ),
  );
  return container;
}
