import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:michi_wiki/app.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/features/breeds/data/i_breeds_repository.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

import '../../fakes/fake_breeds_repository.dart';
import '../../helpers/ui_test_helpers.dart';

/// Mounts the real app (real router, real theme) over a container the test owns.
///
/// The returned container reads the same `appRouterProvider` instance the
/// widget tree watches, so location assertions observe the app's own router.
///
/// The landing reads the breeds notifier, so a repository always answers: by
/// default an empty [FakeBreedsRepository] and a [MemoryImage] factory, which
/// keeps every test off the network.
///
/// [disableAnimations] turns the platform's reduced-motion preference on: it is
/// published through the dispatcher, which is where `MediaQuery` reads it from,
/// so the widget under test sees it through `MediaQuery.disableAnimationsOf`.
Future<ProviderContainer> pumpMichiWikiApp(
  WidgetTester tester, {
  IBreedsRepository? breedsRepository,
  bool disableAnimations = false,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: disableAnimations);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final container = ProviderContainer(
    overrides: [
      breedsRepositoryProvider.overrideWithValue(
        breedsRepository ?? FakeBreedsRepository(),
      ),
      networkImageFactoryProvider.overrideWithValue(
        FakeNetworkImageFactory().call,
      ),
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
