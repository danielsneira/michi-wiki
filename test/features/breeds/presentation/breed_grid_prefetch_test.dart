import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/platform/power_save_service.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breed_grid.dart';
import 'package:michi_wiki/shared/ui/atoms/app_network_image.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

import '../../../helpers/ui_test_helpers.dart';

/// Hand-written double: reports a fixed power-save state, no channel involved.
final class _FixedPowerSaveService extends PowerSaveService {
  const _FixedPowerSaveService(this.mode);

  final bool mode;

  @override
  Future<bool> isPowerSaveMode() async => mode;
}

/// Hand-written double: the platform has not answered yet.
final class _PendingPowerSaveService extends PowerSaveService {
  final Completer<bool> completer = Completer<bool>();

  @override
  Future<bool> isPowerSaveMode() => completer.future;
}

Breed _breed(int index) => Breed(
  id: 'breed-$index',
  name: 'Breed $index',
  description: 'Description $index',
  temperament: 'Temperament $index',
  lifeSpan: '12-15',
  origin: 'Egypt',
  imageUrl: 'https://example.test/cat-$index.jpg',
);

final List<Breed> _nineBreeds = [for (var i = 1; i <= 9; i++) _breed(i)];

/// Enough breeds that the next photo of the last visible card is off screen:
/// a warmed url can be told apart from a painted one.
final List<Breed> _manyBreeds = [for (var i = 1; i <= 30; i++) _breed(i)];

/// Mounts the grid over a scope the test owns, with a recording factory.
///
/// [resolved] waits for the power-save answer before the first card is built,
/// so the measurement is not polluted by the "unknown" frame.
Future<void> _pumpGrid(
  WidgetTester tester, {
  required List<Breed> breeds,
  required FakeNetworkImageFactory factory,
  required PowerSaveService powerSave,
  bool resolved = true,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1200, 900);
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      networkImageFactoryProvider.overrideWithValue(factory.call),
      powerSaveServiceProvider.overrideWithValue(powerSave),
    ],
  );
  addTearDown(container.dispose);
  if (resolved) {
    await container.read(powerSaveModeProvider.future);
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BreedGrid(
            breeds: breeds,
            hasMore: false,
            isLoadingMore: false,
            onLoadMore: () async {},
            imageFactory: factory.call,
            onOpen: (_) {},
            onMore: (_) {},
            onRefresh: () async {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Cards actually built: the lazy list only mounts the rows on screen.
Finder get _cards => find.byType(AppNetworkImage);

int _paintedCards(WidgetTester tester) => _cards.evaluate().length;

void main() {
  testWidgets(
    'power save on: no photo is warmed ahead, every card still paints',
    (tester) async {
      final factory = FakeNetworkImageFactory();

      await _pumpGrid(
        tester,
        breeds: _nineBreeds,
        factory: factory,
        powerSave: const _FixedPowerSaveService(true),
      );

      final cards = _paintedCards(tester);
      expect(cards, greaterThan(0));
      // Exactly one request per painted card, and nothing else: no prefetch.
      expect(factory.callCount, cards);
      expect(find.byType(Image), findsNWidgets(cards));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('power save off: the next photo is warmed ahead', (tester) async {
    final factory = FakeNetworkImageFactory();

    await _pumpGrid(
      tester,
      breeds: _nineBreeds,
      factory: factory,
      powerSave: const _FixedPowerSaveService(false),
    );

    final cards = _paintedCards(tester);
    expect(cards, greaterThan(0));
    // The painted cards plus at least one warmer request.
    expect(factory.callCount, greaterThan(cards));
    expect(find.byType(Image), findsNWidgets(cards));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unanswered platform waits, then warms on a resolved false', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();
    final powerSave = _PendingPowerSaveService();

    await _pumpGrid(
      tester,
      breeds: _manyBreeds,
      factory: factory,
      powerSave: powerSave,
      resolved: false,
    );

    final cards = _paintedCards(tester);
    expect(cards, greaterThan(0));
    // While the answer is outstanding: the visible photos only, no warmer.
    expect(factory.callCount, cards);
    expect(find.byType(Image), findsNWidgets(cards));
    final visibleUrls = factory.requestedUrls.toSet();

    powerSave.completer.complete(false);
    await tester.pumpAndSettle();

    // Resolved normal power: the warmer runs and asks for a photo that was not
    // on screen when the answer was still unknown.
    expect(factory.requestedUrls.toSet().difference(visibleUrls), isNotEmpty);
    expect(find.byType(Image), findsNWidgets(_paintedCards(tester)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a platform that answers power save true never warms', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();
    final powerSave = _PendingPowerSaveService();

    await _pumpGrid(
      tester,
      breeds: _manyBreeds,
      factory: factory,
      powerSave: powerSave,
      resolved: false,
    );

    final cards = _paintedCards(tester);
    expect(cards, greaterThan(0));
    expect(factory.callCount, cards);
    final visibleUrls = factory.requestedUrls.toSet();

    powerSave.completer.complete(true);
    await tester.pumpAndSettle();

    // Power save on: every card still paints, and no off-screen photo is
    // requested, not even the frame that resolved the answer.
    expect(factory.requestedUrls.toSet(), visibleUrls);
    expect(find.byType(Image), findsNWidgets(cards));
    expect(tester.takeException(), isNull);
  });
}
