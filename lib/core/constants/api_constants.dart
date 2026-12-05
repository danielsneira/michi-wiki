/// Endpoint and timeout constants. The API key is NOT here (see `env_keys`).
abstract final class ApiConstants {
  static const String catApiBaseUrl = 'https://api.thecatapi.com/v1';
  static const String breedsPath = '/breeds';
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
