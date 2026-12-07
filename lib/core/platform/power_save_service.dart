import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'power_save_service.g.dart';

/// The one raw native bridge of the app: the device power-save state.
///
/// The channel name and the method name never leave this file; every caller
/// talks to [PowerSaveService] instead of a `String` method name.
const MethodChannel _powerSaveChannel = MethodChannel(
  'com.danielsneira/michi_wiki',
);

/// The single method both platforms implement on [_powerSaveChannel].
const String _isPowerSaveModeMethod = 'isPowerSaveMode';

/// Typed wrapper over the native power-save flag.
///
/// The bridge is an optimisation, never a requirement: a platform that does not
/// implement the method ([MissingPluginException]), a platform error
/// ([PlatformException]) or a `null` answer all resolve to `false`, so the app
/// keeps working and simply keeps its normal prefetch behaviour.
class PowerSaveService {
  const PowerSaveService();

  /// Whether the OS is currently in power-save (low power) mode.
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
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the wrapper holds
/// no state and must not be rebuilt by a listener that comes and goes.
@Riverpod(keepAlive: true)
PowerSaveService powerSaveService(Ref ref) => const PowerSaveService();

/// The resolved power-save state the UI watches.
///
/// Deliberately kept alive: the answer is device-wide and cheap, and a grid
/// rebuilt by a search must not ask the platform again. A caller treats an error
/// as **not** in power save, because [PowerSaveService] maps every failure to
/// `false`; a still-loading state is never treated as permission to prefetch,
/// since a `precacheImage` cannot be cancelled later.
@Riverpod(keepAlive: true)
Future<bool> powerSaveMode(Ref ref) =>
    ref.watch(powerSaveServiceProvider).isPowerSaveMode();
