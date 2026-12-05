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

  testWidgets('an unanswered platform prefetches: unknown is not power save', (
    tester,
  ) async {
    final factory = FakeNetworkImageFactory();

    await _pumpGrid(
      tester,
      breeds: _nineBreeds,
      factory: factory,
      powerSave: _PendingPowerSaveService(),
      resolved: false,
    );

    final cards = _paintedCards(tester);
    expect(factory.callCount, greaterThan(cards));
    expect(find.byType(Image), findsNWidgets(cards));
  });
}
