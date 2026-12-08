sealed class AppException implements Exception {
  const AppException([this.message = '']);

  final String message;
}

final class NetworkException extends AppException {
  const NetworkException([super.message]);

  @override
  String toString() => 'NetworkException($message)';
}

final class ServerException extends AppException {
  const ServerException(this.statusCode, [super.message]);

  final int statusCode;

  @override
  String toString() => 'ServerException($statusCode, $message)';
}

final class ParseException extends AppException {
  const ParseException([super.message]);

  @override
  String toString() => 'ParseException($message)';
}
