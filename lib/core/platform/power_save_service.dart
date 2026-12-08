import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'power_save_service.g.dart';

/// The one raw native bridge of the app, whose name never leaves this file.
const MethodChannel _powerSaveChannel = MethodChannel(
  'com.danielsneira/michi_wiki',
);

/// The single method both platforms implement on [_powerSaveChannel].
const String _isPowerSaveModeMethod = 'isPowerSaveMode';

/// Typed wrapper over the native power-save flag.
///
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
/// `keepAlive`: it holds no state, so a listener that comes and goes must not rebuild it.
@Riverpod(keepAlive: true)
PowerSaveService powerSaveService(Ref ref) => const PowerSaveService();

/// The resolved power-save state the UI watches, kept alive because the answer is
/// device-wide.
///
/// A caller treats an error as **not** in power save, since the service maps every
/// failure to `false`; a still-loading state is never permission to prefetch, because a
/// `precacheImage` cannot be cancelled later.
@Riverpod(keepAlive: true)
Future<bool> powerSaveMode(Ref ref) =>
    ref.watch(powerSaveServiceProvider).isPowerSaveMode();
