/// Endpoint and timeout constants. The API key is NOT here (see `env_keys`).
abstract final class ApiConstants {
  static const String catApiBaseUrl = 'https://api.thecatapi.com/v1';
  static const String breedsPath = '/breeds';

  /// Page size of `/breeds`: 107 breeds are five pages (25 · 4 + 7), so walking
  /// the whole catalog spends 5 of the 10 requests the free plan allows per
  /// minute and leaves room for a search and a detail.
  static const int breedsPageSize = 25;

  /// How long a catalog page or a detail stays in memory, counted from the
  /// write. The server's own `cache-control` is 10 minutes; an hour is an app
  /// decision, not a consequence of that header.
  static const Duration breedsCacheTtl = Duration(hours: 1);

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);

  /// The status the free plan's rate limit answers with (`plans/api_reference.md`
  /// §6 sexies).
  ///
  /// One name for the five places that react to it — the cooldown counter, the
  /// notifier, the detail read and the error view — so a status change never has
  /// to hunt for a literal.
  static const int rateLimitStatus = 429;
}
