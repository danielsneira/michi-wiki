import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/atoms/photo_illustration.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

import '../../../helpers/ui_test_helpers.dart';

const String _url = 'https://example.test/cat.jpg';
const String _nextUrl = 'https://example.test/next-cat.jpg';

/// Hand-written provider that always fails, so the fallback of a photo the
/// user asked for but could not download is observable without a socket.
final class _FailingImageProvider extends ImageProvider<_FailingImageProvider> {
  const _FailingImageProvider();

  @override
  Future<_FailingImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_FailingImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    _FailingImageProvider key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    Future<ImageInfo>.error(Exception('the download failed')),
  );
}

/// Hand-written provider that never delivers a frame: the download stays in
/// flight, which is the only deterministic way to observe the placeholder (the
/// shared fake decodes its 1x1 PNG, so its frame is ready at once).
final class _PendingImageProvider extends ImageProvider<_PendingImageProvider> {
  final Completer<ImageInfo> _never = Completer<ImageInfo>();

  @override
  Future<_PendingImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_PendingImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    _PendingImageProvider key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_never.future);
}

ImageProvider _failingFactory(String url, {int? memCacheWidth}) =>
    const _FailingImageProvider();

ImageProvider _pendingFactory(String url, {int? memCacheWidth}) =>
    _PendingImageProvider();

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

  group('states of the photo', () {
    testWidgets('a failed download shows the splash logo in the reserved box', (
      tester,
    ) async {
      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: const AppNetworkImage(
            imageUrl: _url,
            imageFactory: _failingFactory,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AppNetworkImage.failedImageKey), findsOneWidget);
      expect(
        find.byKey(AppNetworkImage.placeholderKey),
        findsNothing,
        reason: 'a photo that failed is not a breed without a photo',
      );
      // The reserved proportion survives the failure: no hole, no jump.
      final size = tester.getSize(find.byKey(AppNetworkImage.failedImageKey));
      expect(size.width, 320);
      expect(size.width / size.height, closeTo(1.5, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a breed without a photo keeps the design system placeholder', (
      tester,
    ) async {
      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: const AppNetworkImage(
            imageUrl: null,
            imageFactory: _failingFactory,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AppNetworkImage.placeholderKey), findsOneWidget);
      expect(
        find.byKey(AppNetworkImage.failedImageKey),
        findsNothing,
        reason: 'no url never reaches the download, so it cannot have failed',
      );
    });

    testWidgets('the download shows the cat of the splash, never a spinner', (
      tester,
    ) async {
      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: const AppNetworkImage(
            imageUrl: _url,
            imageFactory: _pendingFactory,
          ),
        ),
      );

      expect(find.byKey(AppNetworkImage.loadingKey), findsOneWidget);
      expect(
        find.byKey(AppNetworkImage.placeholderKey),
        findsNothing,
        reason: 'a download in flight is not a breed without a photo',
      );
      expect(
        find.byKey(AppNetworkImage.failedImageKey),
        findsNothing,
        reason: 'a download in flight has not failed yet',
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);

      final plane = tester.widget<DecoratedBox>(
        find.byKey(AppNetworkImage.loadingKey),
      );
      final decoration = plane.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceContainerHigh);
      expect(
        (decoration.image!.image as AssetImage).assetName,
        AppNetworkImage.placeholderIllustration,
        reason: 'the waiting box carries the product illustration, not a plane',
      );
      expect(decoration.image!.opacity, photoIllustrationLowEmphasis);
      // The box keeps the reserved proportion while the photo is missing.
      final size = tester.getSize(find.byType(AppNetworkImage));
      expect(size.width, 320);
      expect(size.width / size.height, closeTo(1.5, 0.01));
    });

    testWidgets('the photo fades in over the motion token', (tester) async {
      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: const AppNetworkImage(
            imageUrl: _url,
            imageFactory: _pendingFactory,
          ),
        ),
      );

      final fade = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(fade.duration, AppDurations.motionFast);
      expect(fade.opacity, 0);
    });

    testWidgets('reduced motion paints the photo with no fade', (tester) async {
      await pumpSharedUi(
        tester,
        _sized(
          width: 320,
          child: const AppNetworkImage(
            imageUrl: _url,
            imageFactory: _pendingFactory,
          ),
        ),
        disableAnimations: true,
      );

      expect(find.byType(AnimatedOpacity), findsNothing);
      expect(find.byKey(AppNetworkImage.loadingKey), findsOneWidget);
    });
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
