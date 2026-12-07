import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/shared/ui/atoms/breed_card_skeleton.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';

import '../../../helpers/ui_test_helpers.dart';

/// Wide enough at 320 logical pixels that the title needs its two lines, which
/// is the tallest a real card gets and the height the skeleton has to match.
const String _longName =
    'Norwegian Forest Cat of the Northern Fjords and Beyond';

Breed _breed() => const Breed(
  id: 'norw',
  name: _longName,
  description: 'A large, sturdy cat.',
  temperament: 'Calm',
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
