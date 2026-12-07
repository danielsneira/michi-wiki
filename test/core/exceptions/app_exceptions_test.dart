import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';

String describe(AppException e) => switch (e) {
  NetworkException() => 'network',
  ServerException(:final statusCode) => 'server $statusCode',
  ParseException() => 'parse',
};

void main() {
  test('exhaustive switch covers exactly the three subtypes', () {
    expect(describe(const NetworkException()), 'network');
    expect(describe(const ServerException(403, 'auth')), 'server 403');
    expect(describe(const ParseException()), 'parse');
  });

  test('ServerException keeps status code and message', () {
    const e = ServerException(403, 'auth');
    expect(e.statusCode, 403);
    expect(e.message, 'auth');
  });

  test('every failure renders its own message', () {
    expect(const NetworkException('down').toString(), 'NetworkException(down)');
    expect(
      const ServerException(403, 'auth').toString(),
      'ServerException(403, auth)',
    );
    expect(const ParseException('bad').toString(), 'ParseException(bad)');
  });
}
