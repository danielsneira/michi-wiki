import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';

void main() {
  test('every failure renders its own message', () {
    expect(const NetworkException('down').toString(), 'NetworkException(down)');
    expect(
      const ServerException(403, 'auth').toString(),
      'ServerException(403, auth)',
    );
    expect(const ParseException('bad').toString(), 'ParseException(bad)');
  });
}
