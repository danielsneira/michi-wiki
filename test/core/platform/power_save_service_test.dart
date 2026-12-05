import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/platform/power_save_service.dart';

/// The one channel the app registers on both platforms.
///
/// The name is asserted to live in a single file under `lib/`, so this copy is
/// the test side of the contract, never a second registration.
const MethodChannel _channel = MethodChannel('com.danielsneira/michi_wiki');
const String _channelName = 'com.danielsneira/michi_wiki';
const String _method = 'isPowerSaveMode';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Answers [method] calls on the channel for one test only.
  void answerWith(Future<Object?>? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(_channel, handler);
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  }

  group('isPowerSaveMode', () {
    test('returns true when the platform reports power save', () async {
      final calls = <MethodCall>[];
      answerWith((call) async {
        calls.add(call);
        return true;
      });

      expect(await const PowerSaveService().isPowerSaveMode(), isTrue);
      expect(calls.single.method, _method);
    });

    test('returns false when the platform reports no power save', () async {
      answerWith((call) async => false);

      expect(await const PowerSaveService().isPowerSaveMode(), isFalse);
    });

    test('an unimplemented platform answers false, not an exception', () async {
      // No mock handler: the platform answers `MissingPluginException`.
      expect(await const PowerSaveService().isPowerSaveMode(), isFalse);
    });

    test('a platform error answers false, not an exception', () async {
      answerWith((call) async => throw PlatformException(code: 'unavailable'));

      expect(await const PowerSaveService().isPowerSaveMode(), isFalse);
    });

    test('a null result answers false', () async {
      answerWith((call) async => null);

      expect(await const PowerSaveService().isPowerSaveMode(), isFalse);
    });
  });

  group('providers', () {
    test('powerSaveServiceProvider exposes the typed wrapper', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(powerSaveServiceProvider), isA<PowerSaveService>());
    });

    test('powerSaveModeProvider resolves the platform answer', () async {
      answerWith((call) async => true);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(await container.read(powerSaveModeProvider.future), isTrue);
      expect(container.read(powerSaveModeProvider).value, isTrue);
    });
  });

  test('the channel name lives in exactly one Dart file under lib', () {
    const serviceFile = 'lib/core/platform/power_save_service.dart';
    final owners = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => file.readAsStringSync().contains(_channelName))
        .map((file) => file.path.replaceAll(Platform.pathSeparator, '/'))
        .toList();

    expect(owners, [serviceFile]);
  });
}
