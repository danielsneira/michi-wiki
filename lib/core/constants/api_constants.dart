/// Endpoint and timeout constants. The API key is NOT here (see `env_keys`).
abstract final class ApiConstants {
  static const String catApiBaseUrl = 'https://api.thecatapi.com/v1';
  static const String breedsPath = '/breeds';

  /// Page size of `/breeds`: 107 breeds are five pages, so walking the whole
  /// catalog spends 5 of the 10 requests the free plan allows per minute and still
  /// leaves room for a search and a detail.
  static const int breedsPageSize = 25;

  /// How long a catalog page or a detail stays in memory, counted from the write.
  /// The server's own `cache-control` is 10 minutes, so the hour is an app decision,
  /// not a consequence of that header.
  static const Duration breedsCacheTtl = Duration(hours: 1);

  /// Deadline for a whole request (`Future.timeout`), not a receive phase:
  /// `http` exposes no separate connect timeout to set.
  static const Duration receiveTimeout = Duration(seconds: 15);

  /// The free plan's rate-limit status; a `429` is never retried automatically.
  static const int rateLimitStatus = 429;
}
