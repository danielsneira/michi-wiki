import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The only files allowed to read the platform directly: the adaptive helper
/// and the route table, whose `pageBuilder` needs the page transition.
const Set<String> platformAwareFiles = {
  'lib/shared/ui/adaptive.dart',
  'lib/core/navigation/app_router.dart',
};

const List<String> platformMarkers = <String>[
  'TargetPlatform',
  'Platform.is',
  'defaultTargetPlatform',
];

/// File names that would mean one screen per platform.
const List<String> duplicatedScreenSuffixes = <String>[
  '_screen_cupertino.dart',
  '_screen_material.dart',
];

Iterable<File> _dartFiles() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

String _relative(File file) =>
    file.path.replaceAll(Platform.pathSeparator, '/');

void main() {
  test('only the adaptive helper and the router read the platform', () {
    final offenders = <String>[];
    for (final file in _dartFiles()) {
      final path = _relative(file);
      if (platformAwareFiles.contains(path)) continue;
      final source = file.readAsStringSync();
      for (final marker in platformMarkers) {
        if (source.contains(marker)) offenders.add('$path -> $marker');
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'platform checks belong to ${platformAwareFiles.join(', ')}',
    );
  });

  test('no screen is duplicated per platform', () {
    final duplicated = _dartFiles()
        .map(_relative)
        .where((path) => duplicatedScreenSuffixes.any(path.endsWith))
        .toList();

    expect(duplicated, isEmpty);
  });
}
