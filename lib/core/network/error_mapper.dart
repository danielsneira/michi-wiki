import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';

/// Maps an HTTP status >= 400 to a [ServerException]; 403 carries `'auth'`.
ServerException mapStatus(int statusCode) {
  if (statusCode == 403) return const ServerException(403, 'auth');
  return ServerException(statusCode);
}

/// Maps transport and decoding errors to an [AppException].
AppException mapTransportError(Object error) {
  if (error is AppException) return error;
  if (error is SocketException ||
      error is http.ClientException ||
      error is TimeoutException) {
    return const NetworkException();
  }
  if (error is FormatException) return ParseException(error.message);
  return ParseException(error.toString());
}
