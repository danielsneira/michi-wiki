import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';

import '../../../helpers/ui_test_helpers.dart';

const String _url = 'https://example.test/cat.jpg';
const String _nextUrl = 'https://example.test/next-cat.jpg';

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
    // The plane carries the illustration of the splash instead of being flat,
    // and it never asks the factory for a provider.
    final plane = tester.widget<DecoratedBox>(
      find.byKey(AppNetworkImage.placeholderKey),
    );
    final decoration = plane.decoration as BoxDecoration;
    expect(
      (decoration.image!.image as AssetImage).assetName,
      AppNetworkImage.placeholderIllustration,
    );
    expect(decoration.color, isNotNull);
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

  group('prefetch', () {
    testWidgets('off by default: only the visible url is requested', (
      tester,
    ) async {
      final factory = FakeNetworkImageFactory();

      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: AppNetworkImage(
            imageUrl: _url,
            nextImageUrl: _nextUrl,
            imageFactory: factory.call,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(factory.requestedUrls, [_url]);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('on: the visible url comes first, then the next one', (
      tester,
    ) async {
      final factory = FakeNetworkImageFactory();

      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: AppNetworkImage(
            imageUrl: _url,
            nextImageUrl: _nextUrl,
            prefetchNext: true,
            imageFactory: factory.call,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(factory.requestedUrls, [_url, _nextUrl]);
      // Both cases paint the photo: prefetching never replaces it.
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<MemoryImage>());
      expect(tester.takeException(), isNull);
    });

    testWidgets('on: the next url is warmed at the visible decoded width', (
      tester,
    ) async {
      final factory = FakeNetworkImageFactory();

      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: AppNetworkImage(
            imageUrl: _url,
            nextImageUrl: _nextUrl,
            prefetchNext: true,
            imageFactory: factory.call,
          ),
        ),
        devicePixelRatio: 3,
        surfaceSize: const Size(600, 800),
      );
      await tester.pumpAndSettle();

      expect(factory.requestedCacheWidths, [960, 960]);
    });

    testWidgets('on: a rebuild does not warm the next url twice', (
      tester,
    ) async {
      final factory = FakeNetworkImageFactory();
      Widget tree() => _sized(
        width: 320,
        child: AppNetworkImage(
          imageUrl: _url,
          nextImageUrl: _nextUrl,
          prefetchNext: true,
          imageFactory: factory.call,
        ),
      );

      await pumpSharedUi(tester, tree());
      await tester.pumpAndSettle();
      await pumpSharedUi(tester, tree());
      await tester.pumpAndSettle();

      expect(
        factory.requestedUrls.where((url) => url == _nextUrl).length,
        1,
        reason: 'the prefetch is guarded, the visible image is not',
      );
      expect(factory.requestedUrls.where((url) => url == _url).length, 2);
    });

    testWidgets('on: a next url equal to the visible one is skipped', (
      tester,
    ) async {
      final factory = FakeNetworkImageFactory();

      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: AppNetworkImage(
            imageUrl: _url,
            nextImageUrl: _url,
            prefetchNext: true,
            imageFactory: factory.call,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(factory.requestedUrls, [_url]);
    });

    testWidgets(
      'on: an empty or missing next url requests only the visible one',
      (tester) async {
        final factory = FakeNetworkImageFactory();

        await pumpSharedUi(
          tester,
          _sized(
            width: 320,
            child: AppNetworkImage(
              imageUrl: _url,
              nextImageUrl: '',
              prefetchNext: true,
              imageFactory: factory.call,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(factory.requestedUrls, [_url]);
      },
    );

    testWidgets('on: a placeholder photo requests nothing at all', (
      tester,
    ) async {
      final factory = FakeNetworkImageFactory();

      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: AppNetworkImage(
            imageUrl: null,
            nextImageUrl: _nextUrl,
            prefetchNext: true,
            imageFactory: factory.call,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AppNetworkImage.placeholderKey), findsOneWidget);
      expect(factory.callCount, 0);
    });
  });
}
