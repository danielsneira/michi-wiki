import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/presentation/widgets/breeds_error_state.dart';

/// Counts the writes to the shared cooldown, so a test can tell who opened it.
final class SpyRateLimitCooldown extends RateLimitCooldown {
  int startCalls = 0;

  @override
  void start() {
    startCalls++;
    super.start();
  }
}

/// The error state over a container the test owns, so the cooldown it watches can
/// be opened before the widget mounts.
Future<SpyRateLimitCooldown> _pumpErrorState(
  WidgetTester tester,
  ProviderContainer container,
) async {
  GoogleFonts.config.allowRuntimeFetching = false;

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: BreedsErrorState(
            error: ServerException(ApiConstants.rateLimitStatus),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return container.read(rateLimitCooldownProvider.notifier)
      as SpyRateLimitCooldown;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('the error state never opens the cooldown itself', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        rateLimitCooldownProvider.overrideWith(SpyRateLimitCooldown.new),
      ],
    );
    addTearDown(container.dispose);

    final cooldown = await _pumpErrorState(tester, container);

    expect(
      cooldown.startCalls,
      0,
      reason: 'the application layer owns the cooldown timer',
    );
    expect(
      find.text(AppStrings.rateLimitMessage(60)),
      findsOneWidget,
      reason: 'an idle counter still paints the full window, never 0 s',
    );
    final retry = tester.widget<TextButton>(
      find.widgetWithText(TextButton, AppStrings.retryActionLabel),
    );
    expect(retry.onPressed, isNull);

    await tester.pump();
    expect(cooldown.startCalls, 0, reason: 'the post frame callback is gone');
  });

  testWidgets('a 429 over a running cooldown keeps the window it had', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        rateLimitCooldownProvider.overrideWith(SpyRateLimitCooldown.new),
      ],
    );
    addTearDown(container.dispose);

    // The application opened the cooldown and 18 seconds already passed.
    final opened = container.read(rateLimitCooldownProvider.notifier);
    opened.start();
    await tester.pump(const Duration(seconds: 18));

    final cooldown = await _pumpErrorState(tester, container);
    expect(identical(cooldown, opened), isTrue, reason: 'one shared counter');
    expect(
      cooldown.startCalls,
      1,
      reason: 'the test is the only caller of start',
    );

    expect(find.text(AppStrings.rateLimitMessage(42)), findsOneWidget);
    await tester.pump();
    expect(
      find.text(AppStrings.rateLimitMessage(42)),
      findsOneWidget,
      reason: 'the widget neither restarts nor resets the window',
    );

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text(AppStrings.rateLimitMessage(41)), findsOneWidget);
    expect(cooldown.startCalls, 1);

    // Run the shared counter out so the test ends with no pending timer.
    await tester.pump(const Duration(seconds: 60));
  });
}
