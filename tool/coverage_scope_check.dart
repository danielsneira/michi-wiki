// Per-scope coverage gate for Catbreeds.
//
// `fvm dart run cover check --min-coverage 80 --exclude-generated` only takes a
// single global threshold, so the stricter 90 % requirement for `lib/core/` and
// `lib/features/breeds/{data,application}/` lives here: this script reads
// `coverage/lcov.info`, sums the lines per scope prefix and exits non-zero when
// any scope is below its minimum. It is not a second coverage framework, only a
// parser for a text file, and it never touches the network.
//
// Usage:
//   fvm flutter test --coverage
//   fvm dart run tool/coverage_scope_check.dart [path/to/lcov.info]

import 'dart:io';

/// Exit code when every scope meets its minimum.
const int exitCodeOk = 0;

/// Exit code when at least one scope is below its minimum.
const int exitCodeBelowMinimum = 1;

/// Exit code when the lcov input is missing or unreadable.
const int exitCodeInputMissing = 2;

/// Default input path, as written by `fvm flutter test --coverage`.
const String defaultLcovPath = 'coverage/lcov.info';

/// Global line-coverage minimum, matching the `cover check` gate.
const int globalMinimumPercent = 80;

/// Strict line-coverage minimum for the critical scopes.
const int strictMinimumPercent = 90;

/// A coverage scope: a label, one or more path prefixes and its minimum.
final class CoverageScope {
  const CoverageScope({
    required this.label,
    required this.prefixes,
    required this.minimumPercent,
  });

  /// Label used in the printed table.
  final String label;

  /// Repository-relative path prefixes that belong to this scope.
  final List<String> prefixes;

  /// Minimum line coverage, in percent.
  final int minimumPercent;

  /// Whether [relativePath] belongs to this scope.
  bool contains(String relativePath) =>
      prefixes.any((prefix) => relativePath.startsWith(prefix));
}

/// The scopes checked on every run.
const List<CoverageScope> coverageScopes = <CoverageScope>[
  CoverageScope(
    label: 'global (lib/)',
    prefixes: <String>['lib/'],
    minimumPercent: globalMinimumPercent,
  ),
  CoverageScope(
    label: 'lib/core/',
    prefixes: <String>['lib/core/'],
    minimumPercent: strictMinimumPercent,
  ),
  CoverageScope(
    label: 'lib/features/breeds/{data,application}/',
    prefixes: <String>[
      'lib/features/breeds/data/',
      'lib/features/breeds/application/',
    ],
    minimumPercent: strictMinimumPercent,
  ),
];

/// Line coverage of a single source file, as reported by lcov.
final class FileLineCoverage {
  const FileLineCoverage({
    required this.path,
    required this.linesFound,
    required this.linesHit,
  });

  /// Repository-relative path of the source file.
  final String path;

  /// Instrumented lines reported with a `DA:` record.
  final int linesFound;

  /// Lines whose hit count is above zero.
  final int linesHit;
}

/// Every record parsed from an lcov file.
final class CoverageReport {
  const CoverageReport(this.files);

  /// Every file in the report, generated files included.
  final List<FileLineCoverage> files;

  /// Files that are excluded from every scope.
  List<FileLineCoverage> get measuredFiles => files
      .where((file) => !isGeneratedPath(file.path))
      .toList(growable: false);

  /// How many generated files the report carries.
  int get generatedFilesSkipped => files.length - measuredFiles.length;
}

/// Aggregated coverage of one scope.
final class ScopeCoverage {
  const ScopeCoverage({
    required this.scope,
    required this.linesFound,
    required this.linesHit,
  });

  /// The scope these numbers belong to.
  final CoverageScope scope;

  /// Sum of the instrumented lines of every file in the scope.
  final int linesFound;

  /// Sum of the covered lines of every file in the scope.
  final int linesHit;

  /// Table label of the scope.
  String get label => scope.label;

  /// Minimum line coverage of the scope, in percent.
  int get minimumPercent => scope.minimumPercent;

  /// Line coverage in percent; zero when the scope has no lines at all.
  double get percent => linesFound == 0 ? 0 : linesHit / linesFound * 100;

  /// Two-decimal rendering of [percent].
  String get formattedPercent => '${percent.toStringAsFixed(2)}%';

  /// Whether the scope has measurable lines and reaches its minimum.
  bool get passes => linesFound > 0 && percent >= scope.minimumPercent;
}

/// Whether [path] is a generated file, which no scope ever counts.
bool isGeneratedPath(String path) =>
    path.endsWith('.g.dart') || path.endsWith('.freezed.dart');

/// Turns an lcov `SF:` value into a repository-relative path.
///
/// `fvm flutter test --coverage` writes absolute paths; the scopes are defined
/// against `lib/`, so everything before the reported `lib/` is dropped.
String normalizeLcovPath(String rawPath) {
  final String path = rawPath.replaceAll(r'\', '/');
  final int marker = path.lastIndexOf('/lib/');
  if (marker >= 0) {
    return path.substring(marker + 1);
  }
  return path;
}

/// Parses lcov contents into one record per source file.
CoverageReport parseLcov(String contents) {
  final List<FileLineCoverage> files = <FileLineCoverage>[];
  String? currentPath;
  int linesFound = 0;
  int linesHit = 0;

  void flush() {
    final String? path = currentPath;
    if (path == null) {
      return;
    }
    if (linesFound > 0) {
      files.add(
        FileLineCoverage(
          path: normalizeLcovPath(path),
          linesFound: linesFound,
          linesHit: linesHit,
        ),
      );
    }
    currentPath = null;
    linesFound = 0;
    linesHit = 0;
  }

  for (final String line in contents.split(RegExp(r'\r?\n'))) {
    if (line.startsWith('SF:')) {
      flush();
      currentPath = line.substring(3).trim();
    } else if (line.startsWith('DA:')) {
      final List<String> parts = line.substring(3).split(',');
      if (parts.length < 2) {
        continue;
      }
      final int hits = int.tryParse(parts[1].trim()) ?? 0;
      linesFound += 1;
      if (hits > 0) {
        linesHit += 1;
      }
    } else if (line == 'end_of_record') {
      flush();
    }
  }
  flush();

  return CoverageReport(files);
}

/// Aggregates [report] for a single [scope].
ScopeCoverage evaluateScope(CoverageReport report, CoverageScope scope) {
  int linesFound = 0;
  int linesHit = 0;
  for (final FileLineCoverage file in report.measuredFiles) {
    if (scope.contains(file.path)) {
      linesFound += file.linesFound;
      linesHit += file.linesHit;
    }
  }
  return ScopeCoverage(
    scope: scope,
    linesFound: linesFound,
    linesHit: linesHit,
  );
}

/// Aggregates [report] for every scope in [coverageScopes].
List<ScopeCoverage> evaluateAllScopes(CoverageReport report) => coverageScopes
    .map((scope) => evaluateScope(report, scope))
    .toList(growable: false);

/// Renders the per-scope table printed by the script.
String renderScopeTable(List<ScopeCoverage> results, {required String source}) {
  final int labelWidth =
      results
          .map((result) => result.label.length)
          .reduce((a, b) => a > b ? a : b) +
      2;
  final StringBuffer buffer = StringBuffer()
    ..writeln('Coverage by scope — $source')
    ..writeln(
      '${'scope'.padRight(labelWidth)}'
      '${'lines'.padLeft(8)}'
      '${'covered'.padLeft(9)}'
      '${'coverage'.padLeft(11)}'
      '${'minimum'.padLeft(10)}'
      '  result',
    );
  for (final ScopeCoverage result in results) {
    buffer.writeln(
      '${result.label.padRight(labelWidth)}'
      '${result.linesFound.toString().padLeft(8)}'
      '${result.linesHit.toString().padLeft(9)}'
      '${result.formattedPercent.padLeft(11)}'
      '${'${result.minimumPercent}.00%'.padLeft(10)}'
      '  ${result.passes ? 'PASS' : 'FAIL'}',
    );
  }
  return buffer.toString();
}

void main(List<String> arguments) {
  final String sourcePath = arguments.isNotEmpty
      ? arguments.first
      : defaultLcovPath;
  final File lcov = File(sourcePath);
  if (!lcov.existsSync()) {
    stderr
      ..writeln('Coverage input not found: $sourcePath')
      ..writeln('Generate it first: fvm flutter test --coverage');
    exitCode = exitCodeInputMissing;
    return;
  }

  final CoverageReport report = parseLcov(lcov.readAsStringSync());
  final List<ScopeCoverage> results = evaluateAllScopes(report);
  stdout
    ..write(renderScopeTable(results, source: sourcePath))
    ..writeln('Generated files skipped: ${report.generatedFilesSkipped}');

  final List<ScopeCoverage> failures = results
      .where((result) => !result.passes)
      .toList(growable: false);
  if (failures.isEmpty) {
    stdout.writeln('Coverage gate: every scope is at or above its minimum.');
    exitCode = exitCodeOk;
    return;
  }

  for (final ScopeCoverage failure in failures) {
    final String detail = failure.linesFound == 0
        ? 'no measurable lines'
        : '${failure.formattedPercent} < ${failure.minimumPercent}%';
    stdout.writeln('Coverage gate failed: ${failure.label} — $detail');
  }
  exitCode = exitCodeBelowMinimum;
}
