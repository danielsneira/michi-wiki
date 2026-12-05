import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/shared/utils/app_durations.dart';

/// The counter is a timer, so every case runs inside a widget test: the test
/// binding owns a fake clock and `tester.pump(duration)` is what advances it.
void main() {
  ProviderContainer containerOf() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  testWidgets('starts idle with the retry allowed', (tester) async {
    final container = containerOf();

    expect(container.read(rateLimitCooldownProvider), 0);
    expect(AppDurations.rateLimitCooldown, const Duration(seconds: 60));
  });

  testWidgets('start opens a full 60 second cooldown', (tester) async {
    final container = containerOf();

    container.read(rateLimitCooldownProvider.notifier).start();

    expect(container.read(rateLimitCooldownProvider), 60);
  });

  testWidgets('one tick per second walks the counter down to zero', (
    tester,
  ) async {
    final container = containerOf();
    container.read(rateLimitCooldownProvider.notifier).start();

    final seconds = <int>[container.read(rateLimitCooldownProvider)];
    for (var elapsed = 0; elapsed < 60; elapsed++) {
      await tester.pump(const Duration(seconds: 1));
      seconds.add(container.read(rateLimitCooldownProvider));
    }

    expect(seconds, [for (var second = 60; second >= 0; second--) second]);
    expect(container.read(rateLimitCooldownProvider), 0);
  });

  testWidgets('the timer stops at zero and does not go negative', (
    tester,
  ) async {
    final container = containerOf();
    container.read(rateLimitCooldownProvider.notifier).start();

    await tester.pump(const Duration(seconds: 60));
    expect(container.read(rateLimitCooldownProvider), 0);

    await tester.pump(const Duration(seconds: 5));
    expect(container.read(rateLimitCooldownProvider), 0);
  });

  testWidgets(
    'a second start restarts the counter without doubling the ticks',
    (tester) async {
      final container = containerOf();
      final notifier = container.read(rateLimitCooldownProvider.notifier);

      notifier.start();
      await tester.pump(const Duration(seconds: 3));
      expect(container.read(rateLimitCooldownProvider), 57);

      notifier.start();
      expect(container.read(rateLimitCooldownProvider), 60);

      await tester.pump(const Duration(seconds: 1));
      // 59, not 58: the previous periodic timer was cancelled, not stacked.
      expect(container.read(rateLimitCooldownProvider), 59);
    },
  );

  testWidgets('disposing the provider cancels the running timer', (
    tester,
  ) async {
    final container = ProviderContainer();
    container.read(rateLimitCooldownProvider.notifier).start();

    container.dispose();
    // A timer still alive here fails the test at teardown, as a pending timer,
    // and would outlive the screen that started it.
    await tester.pump(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
  });
}
