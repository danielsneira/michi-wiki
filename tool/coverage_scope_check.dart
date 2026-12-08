// Per-scope coverage gate: `cover check --min-coverage 80 --exclude-generated` only
// takes one global threshold, so the stricter 90 % rule for `lib/core/` and
// `lib/features/breeds/{data,application}/` lives here.

import 'dart:io';

const int exitCodeOk = 0;

const int exitCodeBelowMinimum = 1;

const int exitCodeInputMissing = 2;

const String defaultLcovPath = 'coverage/lcov.info';

const int globalMinimumPercent = 80;

const int strictMinimumPercent = 90;

final class CoverageScope {
  const CoverageScope({
    required this.label,
    required this.prefixes,
    required this.minimumPercent,
  });

  final String label;

  final List<String> prefixes;

  final int minimumPercent;

  bool contains(String relativePath) =>
      prefixes.any((prefix) => relativePath.startsWith(prefix));
}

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

final class FileLineCoverage {
  const FileLineCoverage({
    required this.path,
    required this.linesFound,
    required this.linesHit,
  });

  final String path;

  /// Instrumented lines reported with a `DA:` record.
  final int linesFound;

  /// Lines whose hit count is above zero.
  final int linesHit;
}

final class CoverageReport {
  const CoverageReport(this.files);

  final List<FileLineCoverage> files;

  List<FileLineCoverage> get measuredFiles => files
      .where((file) => !isGeneratedPath(file.path))
      .toList(growable: false);

  int get generatedFilesSkipped => files.length - measuredFiles.length;
}

final class ScopeCoverage {
  const ScopeCoverage({
    required this.scope,
    required this.linesFound,
    required this.linesHit,
  });

  final CoverageScope scope;

  final int linesFound;

  final int linesHit;

  String get label => scope.label;

  int get minimumPercent => scope.minimumPercent;

  double get percent => linesFound == 0 ? 0 : linesHit / linesFound * 100;

  /// Two decimals, so a 0.004 % miss is visible as such.
  String get formattedPercent => '${percent.toStringAsFixed(2)}%';

  bool get passes => linesFound > 0 && percent >= scope.minimumPercent;
}

bool isGeneratedPath(String path) =>
    path.endsWith('.g.dart') || path.endsWith('.freezed.dart');

/// `--coverage` writes absolute paths, while the scopes are defined against `lib/`.
String normalizeLcovPath(String rawPath) {
  final String path = rawPath.replaceAll(r'\', '/');
  final int marker = path.lastIndexOf('/lib/');
  if (marker >= 0) {
    return path.substring(marker + 1);
  }
  return path;
}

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

List<ScopeCoverage> evaluateAllScopes(CoverageReport report) => coverageScopes
    .map((scope) => evaluateScope(report, scope))
    .toList(growable: false);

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
