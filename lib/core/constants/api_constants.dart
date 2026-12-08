/// Endpoint and timeout constants. The API key is NOT here (see `env_keys`).
abstract final class ApiConstants {
  static const String catApiBaseUrl = 'https://api.thecatapi.com/v1';
  static const String breedsPath = '/breeds';

  /// 107 breeds are five pages, so walking the whole catalog spends 5 of the 10
  /// requests the free plan allows per minute.
  static const int breedsPageSize = 25;

  /// The server's own `cache-control` is 10 minutes, so the hour is an app decision,
  /// not a consequence of that header.
  static const Duration breedsCacheTtl = Duration(hours: 1);

  /// A deadline for the whole request, not a receive phase: `http` exposes no
  /// separate connect timeout to set.
  static const Duration receiveTimeout = Duration(seconds: 15);

  static const int rateLimitStatus = 429;
}
