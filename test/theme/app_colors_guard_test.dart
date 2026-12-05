import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('palette literals live only in app_colors.dart', () {
    const tokensFile = 'lib/core/theme/app_colors.dart';
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && f.path != tokensFile)
        .where((f) => f.readAsStringSync().contains('Color(0x'))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty, reason: 'color literal outside $tokensFile');
  });
}
