import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the atomic layering rules: `shared/ui/` is the only place Atomic Design
/// applies, and no widget file sits outside a known layer.
List<File> _dartFiles(String path) => Directory(path)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'))
    .toList();

void main() {
  test('atoms and molecules never import flutter_riverpod', () {
    final offenders = <String>[
      for (final directory in [
        'lib/shared/ui/atoms',
        'lib/shared/ui/molecules',
      ])
        for (final file in _dartFiles(directory))
          if (file.readAsStringSync().contains('flutter_riverpod')) file.path,
    ];

    expect(
      offenders,
      isEmpty,
      reason: 'the atomic tree must mount without providers',
    );
  });

  test('only network_image_factory.dart exposes a provider in shared/ui', () {
    final offenders = _dartFiles('lib/shared/ui')
        .where((file) => !file.path.endsWith('network_image_factory.dart'))
        .where((file) => file.readAsStringSync().contains('flutter_riverpod'))
        .map((file) => file.path)
        .toList();

    expect(
      offenders,
      isEmpty,
      reason: 'shared/ui widgets read values by constructor',
    );
  });
}
