import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderBase;
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/navigation/app_router_provider.dart';
import 'package:michi_wiki/core/network/http_client_provider.dart';
import 'package:michi_wiki/core/platform/power_save_service.dart';
import 'package:michi_wiki/core/time/clock.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/features/breeds/application/breeds_state.dart';
import 'package:michi_wiki/features/breeds/application/rate_limit_cooldown.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';
import 'package:michi_wiki/features/breeds/data/breeds_repository_provider.dart';
import 'package:michi_wiki/shared/ui/network_image_factory.dart';

import '../../../fakes/fake_breeds_repository.dart';

/// Every provider the widget tree reads across a rebuild.
///
/// An autoDispose one would be thrown away when its last listener leaves — a
/// navigation, a search — and the next read would rebuild it: another /breeds
/// request, another router instance, another platform call. This is the one
/// rule the list pins, name by name.
final List<(String, ProviderBase<Object?>, bool)> _providers = [
  ('appRouterProvider', appRouterProvider, false),
  ('httpClientProvider', httpClientProvider, false),
  ('powerSaveServiceProvider', powerSaveServiceProvider, false),
  ('powerSaveModeProvider', powerSaveModeProvider, false),
  ('clockProvider', clockProvider, false),
  ('breedsApiProvider', breedsApiProvider, false),
  ('breedsRepositoryProvider', breedsRepositoryProvider, false),
  ('breedsNotifierProvider', breedsNotifierProvider, false),
  ('breedsSearchQueryProvider', breedsSearchQueryProvider, false),
  ('breedsSearchDebouncedProvider', breedsSearchDebouncedProvider, false),
  ('breedsAppliedQueryProvider', breedsAppliedQueryProvider, false),
  ('rateLimitCooldownProvider', rateLimitCooldownProvider, false),
  ('networkImageFactoryProvider', networkImageFactoryProvider, false),
];

/// Fails with a plain [Exception] — not an [Error] — on every page read.
final class _BoomRepository extends BreedsRepositoryStub {
  int pageCalls = 0;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    throw Exception('boom');
  }
}

void main() {
  // The control proves the assertion can fail: an autoDispose provider is
  // reported as such, so a green table means something.
  test('the autoDispose check is not vacuous', () {
    final control = Provider.autoDispose<int>((ref) => 1);
    expect(control.isAutoDispose, isTrue);
  });

  for (final (name, provider, autoDispose) in _providers) {
    test('$name survives its last listener', () {
      expect(provider.isAutoDispose, autoDispose, reason: name);
    });
  }

  test('a failure surfaces once, with no automatic retry', () async {
    final repository = _BoomRepository();
    final container = ProviderContainer(
      overrides: [breedsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(breedsNotifierProvider, (_, _) {});
    addTearDown(subscription.close);

    await expectLater(
      container.read(breedsNotifierProvider.future),
      throwsA(isA<Exception>()),
    );
    // Riverpod's own retry backoff starts at a few hundred milliseconds; this
    // window is far longer than the first one, so a retry would be visible.
    await Future<void>.delayed(const Duration(milliseconds: 1400));

    expect(
      repository.pageCalls,
      1,
      reason: 'a 429 or a drop must cost exactly one request',
    );
    expect(
      container.read(breedsNotifierProvider),
      isA<AsyncError<BreedsState>>(),
      reason: 'the failure stays as state for the UI to render',
    );
  });
}
