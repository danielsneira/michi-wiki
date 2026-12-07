import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/env_keys.dart';

void main() {
  test('the configuration failure names the missing define', () {
    const error = EnvConfigException();

    expect(error.message, contains('THECATAPIKEY'));
    expect(error.toString(), 'EnvConfigException: ${error.message}');
  });

  test('the key is the trimmed define, or a configuration failure', () {
    final trimmed = catApiKey.trim();
    if (trimmed.isEmpty) {
      // The suite runs without `--dart-define-from-file=.env`, so the key is
      // absent and bootstrap has to stop with the named failure.
      expect(() => EnvKeys.theCatApiKey, throwsA(isA<EnvConfigException>()));
      expect(EnvKeys.ensureConfigured, throwsA(isA<EnvConfigException>()));
      return;
    }
    expect(EnvKeys.theCatApiKey, trimmed);
    expect(EnvKeys.ensureConfigured, returnsNormally);
  });
}
