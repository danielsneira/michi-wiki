/// The only copy of the API key in the repo, filled at compile time by
/// `--dart-define-from-file=.env`.
const String catApiKey = String.fromEnvironment('THECATAPIKEY');

/// Thrown at bootstrap when the key is missing. Not an [AppException]: it is
/// a configuration error, not a runtime failure.
class EnvConfigException implements Exception {
  const EnvConfigException([
    this.message =
        'Falta THECATAPIKEY. Corré la app con --dart-define-from-file=.env',
  ]);

  final String message;

  @override
  String toString() => 'EnvConfigException: $message';
}

abstract final class EnvKeys {
  /// The trimmed key; throws [EnvConfigException] when it is empty.
  static String get theCatApiKey {
    final key = catApiKey.trim();
    if (key.isEmpty) throw const EnvConfigException();
    return key;
  }

  /// Bootstrap check that `main()` runs before `runApp`.
  static void ensureConfigured() => theCatApiKey;
}
