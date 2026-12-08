import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'power_save_service.g.dart';

const MethodChannel _powerSaveChannel = MethodChannel(
  'com.danielsneira/michi_wiki',
);

const String _isPowerSaveModeMethod = 'isPowerSaveMode';

/// The bridge is an optimisation, never a requirement: a missing plugin, a platform
/// error or a `null` answer all resolve to `false`.
class PowerSaveService {
  const PowerSaveService();

  Future<bool> isPowerSaveMode() async {
    try {
      final result = await _powerSaveChannel.invokeMethod<bool>(
        _isPowerSaveModeMethod,
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// The wrapper itself, injected so tests replace it with a hand-written fake.
@Riverpod(keepAlive: true)
PowerSaveService powerSaveService(Ref ref) => const PowerSaveService();

/// A caller treats an error as **not** in power save, and a still-loading state is
/// never permission to prefetch: a `precacheImage` cannot be cancelled later.
@Riverpod(keepAlive: true)
Future<bool> powerSaveMode(Ref ref) =>
    ref.watch(powerSaveServiceProvider).isPowerSaveMode();
