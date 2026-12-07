import 'package:flutter_test/flutter_test.dart';

import '../../tool/coverage_scope_check.dart';

/// Minimal lcov payload: one core file at 66.67 %, one generated file, one
/// data file at 50 %. Generated files must never reach a scope.
const String lcovBelowMinimum = '''
TN:
SF:/repo/lib/core/theme/app_colors.dart
DA:1,1
DA:2,0
DA:3,5
BRDA:3,0,0,1
LF:3
LH:2
end_of_record
SF:/repo/lib/core/theme/app_colors.g.dart
DA:1,0
DA:2,0
LF:2
LH:0
end_of_record
SF:lib/features/breeds/data/remote_breeds_repository.dart
DA:4,2
DA:5,0
LF:2
LH:1
end_of_record
''';

/// Same shape, but every scope is at or above its minimum: core 100 %,
/// breeds/{data,application} exactly 90 % and global 91.67 %.
const String lcovAtMinimum = '''
SF:lib/core/logger.dart
DA:1,1
DA:2,1
end_of_record
SF:lib/features/breeds/application/breeds_notifier.dart
DA:1,1
DA:2,1
DA:3,1
DA:4,1
DA:5,1
DA:6,1
DA:7,1
DA:8,1
DA:9,1
DA:10,0
end_of_record
''';

ScopeCoverage scopeAt(List<ScopeCoverage> results, String label) =>
    results.firstWhere((result) => result.label == label);

void main() {
  group('parseLcov', () {
    test(
      'reads one record per source file with its found and covered lines',
      () {
        final CoverageReport report = parseLcov(lcovBelowMinimum);

        expect(report.files, hasLength(3));

        final FileLineCoverage core = report.files.first;
        expect(core.path, 'lib/core/theme/app_colors.dart');
        expect(core.linesFound, 3);
        expect(core.linesHit, 2);
      },
    );

    test('counts a line as covered only when its hit count is above zero', () {
      const String lcov =
          'SF:lib/a.dart\n'
          'DA:1,0\n'
          'DA:2,3\n'
          'DA:3,0\n'
          'end_of_record\n';
      final CoverageReport report = parseLcov(lcov);

      expect(report.files.single.linesFound, 3);
      expect(report.files.single.linesHit, 1);
    });

    test('ignores records without source lines', () {
      const String lcov = 'TN:\nend_of_record\n';
      final CoverageReport report = parseLcov(lcov);

      expect(report.files, isEmpty);
    });
  });

  group('normalizeLcovPath', () {
    test('strips the absolute prefix so paths are repository relative', () {
      expect(
        normalizeLcovPath('/Users/someone/repo/lib/core/app_colors.dart'),
        'lib/core/app_colors.dart',
      );
    });

    test('keeps a path that is already repository relative', () {
      expect(
        normalizeLcovPath('lib/core/app_colors.dart'),
        'lib/core/app_colors.dart',
      );
    });

    test('keeps a path outside lib untouched', () {
      expect(normalizeLcovPath('/tmp/generated.dart'), '/tmp/generated.dart');
    });
  });

  group('isGeneratedPath', () {
    test('detects the generated file suffixes', () {
      expect(isGeneratedPath('lib/a.g.dart'), isTrue);
      expect(isGeneratedPath('lib/a.freezed.dart'), isTrue);
      expect(isGeneratedPath('lib/a.dart'), isFalse);
    });
  });

  group('evaluateAllScopes', () {
    test('groups lines by scope prefix and skips generated files', () {
      final List<ScopeCoverage> results = evaluateAllScopes(
        parseLcov(lcovBelowMinimum),
      );

      expect(results, hasLength(coverageScopes.length));

      final ScopeCoverage global = scopeAt(results, 'global (lib/)');
      expect(global.linesFound, 5);
      expect(global.linesHit, 3);

      final ScopeCoverage core = scopeAt(results, 'lib/core/');
      expect(core.linesFound, 3);
      expect(core.linesHit, 2);

      final ScopeCoverage breeds = scopeAt(
        results,
        'lib/features/breeds/{data,application}/',
      );
      expect(breeds.linesFound, 2);
      expect(breeds.linesHit, 1);
    });

    test('fails every scope whose coverage is below its minimum', () {
      final List<ScopeCoverage> results = evaluateAllScopes(
        parseLcov(lcovBelowMinimum),
      );

      expect(scopeAt(results, 'global (lib/)').percent, closeTo(60, 0.01));
      expect(scopeAt(results, 'lib/core/').percent, closeTo(66.67, 0.01));
      expect(
        scopeAt(results, 'lib/features/breeds/{data,application}/').percent,
        closeTo(50, 0.01),
      );
      expect(results.every((result) => result.passes), isFalse);
    });

    test('passes every scope at or above its minimum', () {
      final List<ScopeCoverage> results = evaluateAllScopes(
        parseLcov(lcovAtMinimum),
      );

      final ScopeCoverage global = scopeAt(results, 'global (lib/)');
      final ScopeCoverage core = scopeAt(results, 'lib/core/');
      final ScopeCoverage breeds = scopeAt(
        results,
        'lib/features/breeds/{data,application}/',
      );

      expect(global.percent, closeTo(91.67, 0.01));
      expect(core.formattedPercent, '100.00%');
      expect(breeds.percent, closeTo(90, 0.01));
      expect(results.every((result) => result.passes), isTrue);
    });

    test('fails a scope with no measurable lines', () {
      const String lcov =
          'SF:lib/features/breeds/data/a.dart\nDA:1,1\nend_of_record\n';
      final List<ScopeCoverage> results = evaluateAllScopes(parseLcov(lcov));
      final ScopeCoverage core = scopeAt(results, 'lib/core/');

      expect(core.linesFound, 0);
      expect(core.percent, 0);
      expect(core.passes, isFalse);
    });
  });

  group('renderScopeTable', () {
    test('prints one row per scope with its percent, minimum and result', () {
      final List<ScopeCoverage> results = evaluateAllScopes(
        parseLcov(lcovAtMinimum),
      );
      final String table = renderScopeTable(
        results,
        source: 'coverage/lcov.info',
      );

      expect(table, contains('coverage/lcov.info'));
      expect(table, contains('global (lib/)'));
      expect(table, contains('lib/core/'));
      expect(table, contains('lib/features/breeds/{data,application}/'));
      expect(table, contains('91.67%'));
      expect(table, contains('80.00%'));
      expect(table, contains('PASS'));
      expect(table, isNot(contains('FAIL')));
    });
  });
}
