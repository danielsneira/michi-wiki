/// Domain failures that the UI renders. Sealed so `switch` is exhaustive.
sealed class AppException implements Exception {
  const AppException([this.message = '']);

  final String message;
}

/// No connection, timeout or transport failure.
final class NetworkException extends AppException {
  const NetworkException([super.message]);

  @override
  String toString() => 'NetworkException($message)';
}

/// The server answered with a status >= 400.
final class ServerException extends AppException {
  const ServerException(this.statusCode, [super.message]);

  final int statusCode;

  @override
  String toString() => 'ServerException($statusCode, $message)';
}

/// The body could not be decoded into the expected shape.
final class ParseException extends AppException {
  const ParseException([super.message]);

  @override
  String toString() => 'ParseException($message)';
}
