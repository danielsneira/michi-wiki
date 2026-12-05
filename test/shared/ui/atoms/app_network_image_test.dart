import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';

import '../../../helpers/ui_test_helpers.dart';

const String _url = 'https://example.test/cat.jpg';

Widget _sized({required double width, required Widget child}) => SizedBox(
  width: width,
  child: AspectRatio(aspectRatio: 3 / 2, child: child),
);

void main() {
  testWidgets('decodes at the logical width times the device pixel ratio', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(
      tester,
      _sized(
        width: 320,
        child: AppNetworkImage(imageUrl: _url, imageFactory: factory.call),
      ),
      devicePixelRatio: 3,
      surfaceSize: const Size(600, 800),
    );

    expect(factory.callCount, 1);
    expect(factory.requestedUrls.single, _url);
    expect(factory.requestedCacheWidths.single, 960);
    expect(tester.takeException(), isNull);
  });

  testWidgets('caps the decoded width at 1080 physical pixels', (tester) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(
      tester,
      _sized(
        width: 500,
        child: AppNetworkImage(imageUrl: _url, imageFactory: factory.call),
      ),
      devicePixelRatio: 3,
      surfaceSize: const Size(800, 800),
    );

    expect(factory.requestedCacheWidths.single, 1080);
  });

  testWidgets('scales the request down on a low density screen', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(
      tester,
      _sized(
        width: 320,
        child: AppNetworkImage(imageUrl: _url, imageFactory: factory.call),
      ),
      devicePixelRatio: 2,
      surfaceSize: const Size(600, 800),
    );

    expect(factory.requestedCacheWidths.single, 640);
  });

  testWidgets('a null url draws the placeholder and never calls the factory', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(
      tester,
      _sized(
        width: 320,
        child: AppNetworkImage(imageUrl: null, imageFactory: factory.call),
      ),
    );

    expect(find.byKey(AppNetworkImage.placeholderKey), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(factory.callCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'an empty url draws the placeholder and never calls the factory',
    (tester) async {
      final factory = FakeNetworkImageFactory();

      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: AppNetworkImage(imageUrl: '', imageFactory: factory.call),
        ),
      );

      expect(find.byKey(AppNetworkImage.placeholderKey), findsOneWidget);
      expect(factory.callCount, 0);
    },
  );

  testWidgets('a real url paints the injected provider', (tester) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(
      tester,
      _sized(
        width: 320,
        child: AppNetworkImage(imageUrl: _url, imageFactory: factory.call),
      ),
    );
    await tester.pumpAndSettle();

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
    expect(factory.callCount, 1);
  });
}
