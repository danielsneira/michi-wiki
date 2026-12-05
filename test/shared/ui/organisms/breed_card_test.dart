import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';
import 'package:michi_wiki/shared/ui/organisms/breed_card.dart';

import '../../../helpers/ui_test_helpers.dart';

const String _imageUrl = 'https://example.test/cat.jpg';

Breed _breed({
  String? origin = 'Egypt',
  int? intelligence,
  String? imageUrl = _imageUrl,
}) => Breed(
  id: 'emau',
  name: 'Egyptian Mau',
  description: 'A spotted cat.',
  temperament: 'Active',
  lifeSpan: '12-15',
  origin: origin,
  intelligence: intelligence,
  imageUrl: imageUrl,
);

Widget _card(
  Breed breed, {
  required NetworkImageFactory imageFactory,
  void Function(Breed breed)? onOpen,
  void Function(Breed breed)? onMore,
}) => SizedBox(
  width: 320,
  child: BreedCard(
    breed: breed,
    imageFactory: imageFactory,
    onOpen: onOpen ?? (_) {},
    onMore: onMore ?? (_) {},
  ),
);

void main() {
  testWidgets('draws name row, photo and foot row from top to bottom', (
    tester,
  ) async {
    await pumpSharedUi(
      tester,
      _card(
        _breed(intelligence: 5),
        imageFactory: FakeNetworkImageFactory().call,
      ),
    );

    expect(find.text('Egyptian Mau'), findsOneWidget);
    expect(find.text(AppStrings.moreActionLabel), findsOneWidget);
    expect(find.text(AppStrings.originLabel), findsOneWidget);
    expect(find.text(AppStrings.intelligenceLabel), findsOneWidget);
    expect(find.text('Egypt'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);

    // The card label is `País de origen`, never the detail label.
    expect(find.text(AppStrings.detailCountryLabel), findsNothing);

    final nameTop = tester.getTopLeft(find.text('Egyptian Mau')).dy;
    final photoTop = tester.getTopLeft(find.byType(AppNetworkImage)).dy;
    final footTop = tester.getTopLeft(find.text(AppStrings.originLabel)).dy;

    expect(nameTop, lessThan(photoTop));
    expect(photoTop, lessThan(footTop));
  });

  testWidgets('Más... calls onMore without opening the card', (tester) async {
    final breed = _breed(intelligence: 5);
    final opened = <Breed>[];
    final more = <Breed>[];

    await pumpSharedUi(
      tester,
      _card(
        breed,
        imageFactory: FakeNetworkImageFactory().call,
        onOpen: opened.add,
        onMore: more.add,
      ),
    );

    await tester.tap(find.text(AppStrings.moreActionLabel));
    await tester.pumpAndSettle();

    expect(more, <Breed>[breed]);
    expect(opened, isEmpty);
  });

  testWidgets('tapping the card calls onOpen with its breed', (tester) async {
    final breed = _breed(intelligence: 5);
    final opened = <Breed>[];
    final more = <Breed>[];

    await pumpSharedUi(
      tester,
      _card(
        breed,
        imageFactory: FakeNetworkImageFactory().call,
        onOpen: opened.add,
        onMore: more.add,
      ),
    );

    await tester.tap(find.text('Egyptian Mau'));
    await tester.pumpAndSettle();

    expect(opened, <Breed>[breed]);
    expect(more, isEmpty);
  });

  testWidgets(
    'missing origin and intelligence show em dashes and keep height',
    (tester) async {
      await pumpSharedUi(
        tester,
        _card(
          _breed(intelligence: 5),
          imageFactory: FakeNetworkImageFactory().call,
        ),
      );
      final fullHeight = tester.getSize(find.byType(BreedCard)).height;
      expect(find.text(AppStrings.emptyValue), findsNothing);

      await pumpSharedUi(
        tester,
        _card(
          _breed(origin: null),
          imageFactory: FakeNetworkImageFactory().call,
        ),
      );

      expect(find.text(AppStrings.originLabel), findsOneWidget);
      expect(find.text(AppStrings.intelligenceLabel), findsOneWidget);
      expect(find.text(AppStrings.emptyValue), findsNWidgets(2));
      expect(find.text('null'), findsNothing);
      expect(tester.getSize(find.byType(BreedCard)).height, fullHeight);
    },
  );

  testWidgets('a null image url draws the placeholder without calling the '
      'factory', (tester) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(
      tester,
      _card(_breed(imageUrl: null), imageFactory: factory.call),
    );

    expect(find.byKey(AppNetworkImage.placeholderKey), findsOneWidget);
    expect(factory.callCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the photo comes from the injected factory, never the network', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(tester, _card(_breed(), imageFactory: factory.call));
    await tester.pumpAndSettle();

    expect(factory.callCount, 1);
    expect(factory.requestedUrls.single, _imageUrl);
    expect(find.byType(AppNetworkImage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a next breed the card never warms another photo', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(tester, _card(_breed(), imageFactory: factory.call));
    await tester.pumpAndSettle();

    final atom = tester.widget<AppNetworkImage>(find.byType(AppNetworkImage));
    expect(atom.prefetchNext, isFalse);
    expect(atom.nextImageUrl, isNull);
    expect(factory.requestedUrls, [_imageUrl]);
  });

  testWidgets('the grid hands the next photo and the prefetch flag down', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();

    await pumpSharedUi(
      tester,
      SizedBox(
        width: 320,
        child: BreedCard(
          breed: _breed(),
          imageFactory: factory.call,
          nextImageUrl: 'https://example.test/next-cat.jpg',
          prefetchNext: true,
          onOpen: (_) {},
          onMore: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(factory.requestedUrls, [
      _imageUrl,
      'https://example.test/next-cat.jpg',
    ]);
    expect(find.byType(Image), findsOneWidget);
  });
}
