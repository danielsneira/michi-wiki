import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/atoms/breed_card_skeleton.dart';
import 'package:michi_wiki/shared/ui/atoms/photo_illustration.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';

import '../../../helpers/ui_test_helpers.dart';

/// Wide enough at 320 logical pixels that the title needs its two lines, which
/// is the tallest a real card gets and the height the skeleton has to match.
const String _longName =
    'Norwegian Forest Cat of the Northern Fjords and Beyond';

Breed _breed({String temperament = 'Calm'}) => Breed(
  id: 'norw',
  name: _longName,
  description: 'A large, sturdy cat.',
  temperament: temperament,
  lifeSpan: '14-16',
  origin: 'Norway',
  intelligence: 4,
  imageUrl: 'https://example.test/cat.jpg',
);

void main() {
  testWidgets('measures the same as a card with a two line title', (
    tester,
  ) async {
    const width = 320.0;

    await pumpSharedUi(
      tester,
      const SizedBox(width: width, child: BreedCardSkeleton()),
    );
    final skeleton = tester.getSize(find.byType(BreedCardSkeleton));

    await pumpSharedUi(
      tester,
      SizedBox(
        width: width,
        child: BreedCard(
          breed: _breed(),
          imageFactory: FakeNetworkImageFactory().call,
          onOpen: (_) {},
          onMore: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = tester.getSize(find.byType(BreedCard));

    expect(skeleton.width, card.width);
    expect(
      skeleton.height,
      closeTo(card.height, 0.5),
      reason: 'the skeleton stands in for the card: the list must not jump',
    );
  });

  testWidgets('matches a card whose foot value takes two lines', (
    tester,
  ) async {
    const width = 320.0;
    const longTemperament =
        'Affectionate, Curious, Gentle, Intelligent, Interactive, Lively, '
        'Loyal, Playful, Sensible, Social';

    await pumpSharedUi(
      tester,
      const SizedBox(width: width, child: BreedCardSkeleton()),
    );
    final skeleton = tester.getSize(find.byType(BreedCardSkeleton));

    await pumpSharedUi(
      tester,
      SizedBox(
        width: width,
        child: BreedCard(
          breed: _breed(temperament: longTemperament),
          imageFactory: FakeNetworkImageFactory().call,
          onOpen: (_) {},
          onMore: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = tester.getSize(find.byType(BreedCard));

    expect(
      skeleton.height,
      closeTo(card.height, 0.5),
      reason: 'the skeleton stands in for the tallest card, not the shortest',
    );
  });

  testWidgets('the photo block carries the splash cat, like the placeholder', (
    tester,
  ) async {
    await pumpSharedUi(
      tester,
      const SizedBox(width: 320, child: BreedCardSkeleton()),
    );

    final plane = tester.widget<DecoratedBox>(
      find.byKey(BreedCardSkeleton.photoKey),
    );
    final decoration = plane.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceContainerHigh);
    expect(
      (decoration.image!.image as AssetImage).assetName,
      AppNetworkImage.placeholderIllustration,
      reason: 'the skeleton reuses the illustration of the empty photo',
    );
    expect(
      decoration.image!.opacity,
      photoIllustrationLowEmphasis,
      reason: 'low emphasis: the cat never competes with a real photo',
    );
    // DecorationImage is not an Image widget, so the photo count of every
    // other test of the card stays what it was.
    expect(find.byType(Image), findsNothing);

    // The illustrated plane is exactly the photo block: full card width, 3:2.
    final photo = tester.getSize(find.byKey(BreedCardSkeleton.photoKey));
    expect(photo.width, 320);
    expect(
      photo.width / photo.height,
      closeTo(AppSpacing.cardPhotoAspect, 0.01),
    );
  });

  testWidgets(
    'the cat fits whole in the narrowest grid photo, even at text scale 2',
    (tester) async {
      // The narrowest compact phone the grid serves: one column and `space16`
      // of padding on each side (`BreedGrid`).
      const viewportWidth = 320.0;
      const cardWidth = viewportWidth - AppSpacing.space16 * 2;

      await pumpSharedUi(
        tester,
        const SizedBox(width: cardWidth, child: BreedCardSkeleton()),
        textScale: 2,
      );

      final photo = tester.getSize(find.byKey(BreedCardSkeleton.photoKey));
      final plane = tester.widget<DecoratedBox>(
        find.byKey(BreedCardSkeleton.photoKey),
      );
      final decoration = plane.decoration as BoxDecoration;
      expect(
        (decoration.image!.image as AssetImage).assetName,
        photoIllustrationAsset,
        reason: 'the measurement only means something if the cat is painted',
      );
      final intrinsic = await _illustrationSize(tester);
      // The exact fit the decoration uses: scaleDown never upscales and never
      // crops, so the destination has to stay inside the reserved photo box.
      final fitted = applyBoxFit(BoxFit.scaleDown, intrinsic, photo);

      expect(
        fitted.destination.width,
        lessThanOrEqualTo(photo.width),
        reason: 'a wider fit would be cropped by the photo box',
      );
      expect(
        fitted.destination.height,
        lessThanOrEqualTo(photo.height),
        reason: 'a taller fit would be cropped by the photo box',
      );
    },
  );

  testWidgets('is a static structure: no shimmer, no pulse, no spinner', (
    tester,
  ) async {
    await pumpSharedUi(
      tester,
      const SizedBox(width: 320, child: BreedCardSkeleton()),
    );

    final blocks = tester
        .widgetList<ColoredBox>(
          find.descendant(
            of: find.byType(BreedCardSkeleton),
            matching: find.byType(ColoredBox),
          ),
        )
        .toList();
    expect(blocks, isNotEmpty);
    expect(
      blocks.every((block) => block.color == AppColors.surfaceContainerHigh),
      isTrue,
      reason: 'placeholders are static planes in surface_container_high',
    );
    expect(find.byType(AnimatedOpacity), findsNothing);
    expect(find.byType(AnimatedContainer), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

/// Natural size of the splash cat, decoded from the bundled asset.
Future<Size> _illustrationSize(WidgetTester tester) async {
  Size? size;
  await tester.runAsync(() async {
    final data = await rootBundle.load(photoIllustrationAsset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    size = Size(frame.image.width.toDouble(), frame.image.height.toDouble());
    frame.image.dispose();
    codec.dispose();
  });
  return size!;
}
