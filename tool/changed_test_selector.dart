import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

// Ponytail: Retain UTF-16 slicing without adding a characters dependency.
// Upgrade to package:characters if these paths become user-facing text.
extension on String {
  String _slice(int start, [int? end]) =>
      String.fromCharCodes(codeUnits.getRange(start, end ?? length));
}

/// Selection mode for changed-test execution.
enum SelectionMode { full, affected, none }

/// One file row from a Git change range.
class ChangedFile {
  new({required this.status, this.oldPath, this.newPath}) {
    if (status != 'added' &&
        status != 'modified' &&
        status != 'deleted' &&
        status != 'renamed') {
      throw ArgumentError.value(status, 'status', 'Unsupported change status');
    }
  }

  const new added(String path)
    : status = 'added',
      oldPath = null,
      newPath = path;

  const new modified(String path)
    : status = 'modified',
      oldPath = path,
      newPath = path;

  const new deleted(String path)
    : status = 'deleted',
      oldPath = path,
      newPath = null;

  const new renamed({
    required String this.oldPath,
    required String this.newPath,
  }) : status = 'renamed';

  final String status;
  final String? oldPath;
  final String? newPath;
}

/// Immutable selector output.
class SelectionResult {
  new({
    required this.mode,
    required Map<String, List<String>> packages,
    required this.reason,
  }) : packages = _freezePackages(packages);

  factory fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Manifest must be an object');
    }
    final modeValue = value['mode'];
    final reasonValue = value['reason'];
    if (modeValue is! String ||
        (reasonValue != null && reasonValue is! String)) {
      throw const FormatException('Manifest mode is required');
    }
    final mode = switch (modeValue) {
      'full' => SelectionMode.full,
      'affected' => SelectionMode.affected,
      'none' => SelectionMode.none,
      _ => throw const FormatException('Invalid manifest mode'),
    };
    final rawPackages = value['packages'];
    final packages = <String, List<String>>{};
    if (rawPackages != null) {
      if (rawPackages is! Map) throw const FormatException('Invalid packages');
      for (final entry in rawPackages.entries) {
        if (entry.key is! String ||
            entry.value is! List ||
            (entry.value as List).any((path) => path is! String)) {
          throw const FormatException('Invalid package paths');
        }
        final paths = (entry.value as List).cast<String>();
        if (entry.key == '' || paths.isEmpty) {
          throw const FormatException('Invalid package paths');
        }
        packages[entry.key as String] = paths;
      }
    }
    if (mode != SelectionMode.affected && packages.isNotEmpty) {
      throw const FormatException('Only affected manifests may list packages');
    }
    if (mode == SelectionMode.affected && packages.isEmpty) {
      throw const FormatException('Affected manifest has no packages');
    }

    return SelectionResult(
      mode: mode,
      packages: packages,
      reason: reasonValue as String? ?? '',
    );
  }

  final SelectionMode mode;
  final Map<String, List<String>> packages;
  final String reason;

  /// Returns values accepted by `jsonEncode`.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{'mode': mode.name, 'reason': reason};
    if (packages.isNotEmpty || mode == SelectionMode.affected) {
      json['packages'] = packages;
    }

    return json;
  }

  static Map<String, List<String>> _freezePackages(
    Map<String, List<String>> packages,
  ) {
    final frozen = <String, List<String>>{};
    for (final entry in packages.entries) {
      final paths = entry.value.toSet().toList()..sort();
      frozen[entry.key] = List.unmodifiable(paths);
    }

    return Map.unmodifiable(frozen);
  }
}

/// One historical duration sample for a test entrypoint.
class TestTiming {
  const new({required this.durationMs, required this.sampleCount});

  factory fromJson(Object? value) {
    if (value is! Map ||
        value['durationMs'] is! num ||
        value['sampleCount'] is! num) {
      throw const FormatException('Invalid test timing');
    }
    final durationMs = (value['durationMs'] as num).toInt();
    final sampleCount = (value['sampleCount'] as num).toInt();
    if (durationMs < 1 || sampleCount < 1) {
      throw const FormatException('Invalid test timing values');
    }

    return .new(durationMs: durationMs, sampleCount: sampleCount);
  }

  final int durationMs;
  final int sampleCount;

  Map<String, Object> toJson() => {
    'durationMs': durationMs,
    'sampleCount': sampleCount,
  };
}

/// Versioned historical test timing data used to balance CI shards.
class TestTimingDatabase {
  const new({
    required this.generatedAt,
    required this.sourceSha,
    required this.packages,
  });

  factory fromJson(Object? value) {
    if (value is! Map || value['schemaVersion'] != 1) {
      throw const FormatException('Unsupported timing database');
    }
    final generatedAtValue = value['generatedAt'];
    final sourceSha = value['sourceSha'];
    final rawPackages = value['packages'];
    if (generatedAtValue is! String ||
        sourceSha is! String ||
        rawPackages is! Map) {
      throw const FormatException('Invalid timing database');
    }
    final generatedAt = DateTime.tryParse(generatedAtValue)?.toUtc();
    if (generatedAt == null || sourceSha.isEmpty) {
      throw const FormatException('Invalid timing database metadata');
    }

    final packages = <String, Map<String, TestTiming>>{};
    for (final packageEntry in rawPackages.entries) {
      if (packageEntry.key is! String || packageEntry.value is! Map) {
        throw const FormatException('Invalid timing package');
      }
      final timings = <String, TestTiming>{};
      for (final timingEntry in (packageEntry.value as Map).entries) {
        if (timingEntry.key is! String || timingEntry.key == '') {
          throw const FormatException('Invalid timing path');
        }
        timings[timingEntry.key as String] = .fromJson(timingEntry.value);
      }
      packages[packageEntry.key as String] = Map.unmodifiable(timings);
    }

    return .new(
      generatedAt: generatedAt,
      sourceSha: sourceSha,
      packages: Map.unmodifiable(packages),
    );
  }

  final DateTime generatedAt;
  final String sourceSha;
  final Map<String, Map<String, TestTiming>> packages;

  bool get isFresh {
    final age = DateTime.now().toUtc().difference(generatedAt);

    return age >= .zero && age <= const Duration(days: 30);
  }

  Map<String, Object> toJson() => {
    'schemaVersion': 1,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'sourceSha': sourceSha,
    'packages': {
      for (final packageEntry in packages.entries)
        packageEntry.key: {
          for (final timingEntry in packageEntry.value.entries)
            timingEntry.key: timingEntry.value.toJson(),
        },
    },
  };
}

/// Parses NUL-delimited `git diff --name-status --find-renames -z` output.
List<ChangedFile> parseNameStatus(String output) {
  if (output.isEmpty) {
    return const [];
  }
  final fields = output.split('\u0000');
  if (fields.last.isEmpty) {
    final _ = fields.removeLast();
  }
  final changes = <ChangedFile>[];
  var index = 0;
  while (index < fields.length) {
    final status = fields[index++];
    if (status == 'A' || status == 'M' || status == 'D') {
      if (index >= fields.length) {
        throw const FormatException('Malformed name-status record');
      }
      final path = _normalizePath(fields[index++]);
      changes.add(switch (status) {
        'A' => ChangedFile.added(path),
        'M' => ChangedFile.modified(path),
        _ => ChangedFile.deleted(path),
      });
      continue;
    }
    if (RegExp(r'^R\d{1,3}$').hasMatch(status)) {
      if (index + 1 >= fields.length) {
        throw const FormatException('Malformed rename record');
      }
      final oldPath = _normalizePath(fields[index++]);
      final newPath = _normalizePath(fields[index++]);
      changes.add(ChangedFile.renamed(oldPath: oldPath, newPath: newPath));
      continue;
    }
    throw FormatException('Unsupported or malformed status: $status');
  }

  return List.unmodifiable(changes);
}

/// Builds stable, serialized reverse graph for callers that need to inspect it.
/// Values contain comma-separated, sorted dependent paths; selection uses the
/// lossless internal set representation instead.
Map<String, String> buildReverseImportGraph(
  Map<String, String> sources,
  Map<String, String> packageRoots,
) {
  final reverse = _buildReverseGraph(sources, packageRoots);
  final result = <String, String>{};
  for (final path in reverse.keys.toList()..sort()) {
    final dependents = reverse[path]!.toList()..sort();
    result[path] = dependents.join(',');
  }

  return result;
}

SelectionResult? _terminalSelection(List<ChangedFile> changes) {
  final paths = <String>{};
  try {
    for (final change in changes) {
      if (!_isValidChangedFile(change)) {
        return _full('Malformed changed file record.');
      }
      for (final path in [change.oldPath, change.newPath]) {
        if (path != null) {
          final _ = paths.add(_normalizePath(path));
        }
      }
    }
  } on FormatException {
    return _full('Malformed changed path.');
  }

  if (paths.isEmpty) {
    return SelectionResult(
      mode: .none,
      packages: const {},
      reason: 'No executable test input.',
    );
  }

  if (paths.any(_isGlobal)) {
    return _full('Global or ambiguous test input.');
  }
  if (paths.every(_isDocumentation)) {
    return SelectionResult(
      mode: .none,
      packages: const {},
      reason: 'No executable test input.',
    );
  }

  return null;
}

/// Selects a conservative result from changed paths.
SelectionResult selectChangedTests({
  required List<ChangedFile> changes,
  required Map<String, String> headSources,
  required Map<String, String> baseSources,
  required Map<String, String> packageRoots,
  Set<String> serverpodPackageRoots = const {},
}) {
  final terminal = _terminalSelection(changes);
  if (terminal != null) return terminal;
  final paths = <String>{
    for (final change in changes)
      for (final path in [change.oldPath, change.newPath])
        if (path != null) _normalizePath(path),
  };

  final roots = <String, String>{};
  try {
    for (final entry in packageRoots.entries) {
      roots[entry.key] = _normalizePath(entry.value);
    }
    final unsupportedPaths = paths.where(
      (path) => !_isSupportedDartPath(path, roots.values),
    );
    if (unsupportedPaths.any((path) => !_isNonExecutablePath(path))) {
      return _full('Unsupported test input.');
    }
    if (unsupportedPaths.length == paths.length) {
      return SelectionResult(
        mode: .none,
        packages: const {},
        reason: 'No executable test input.',
      );
    }

    if (_hasOpaqueRuntimeChange(
      changes,
      roots,
      headSources: headSources,
      baseSources: baseSources,
    )) {
      return _full('Known opaque runtime behavior in changed package.');
    }

    final headGraph = _buildReverseGraph(headSources, roots);
    final baseGraph = _buildReverseGraph(baseSources, roots);
    final reverse = _mergeGraphs(headGraph, baseGraph);
    final serverpodRoots = {
      for (final root in serverpodPackageRoots) _normalizePath(root),
    };
    final candidates = _currentTestCandidates(
      headSources,
      roots,
      serverpodPackageRoots: serverpodRoots,
    );
    final selected = <String>{};

    for (final change in changes) {
      for (final path in [change.oldPath, change.newPath]) {
        if (path == null) continue;
        final normalized = _normalizePath(path);
        if (candidates.contains(normalized)) {
          final _ = selected.add(normalized);
        }
        if (!normalized.endsWith('.dart')) continue;
        _addReverseClosure(normalized, reverse, selected, candidates);
      }
    }

    final packages = <String, List<String>>{};
    for (final path in selected.toList()..sort()) {
      final root = _packageRootFor(path, roots.values);
      if (root == null) continue;
      packages.putIfAbsent(root, () => []).add(path._slice(root.length + 1));
    }
    for (final packagePaths in packages.values) {
      packagePaths.sort();
    }
    if (packages.isEmpty) {
      return SelectionResult(
        mode: .none,
        packages: const {},
        reason: 'No affected current test files.',
      );
    }

    return SelectionResult(
      mode: .affected,
      packages: packages,
      reason: 'reverse import impact',
    );
  } on Object catch (_) {
    // Ponytail: Any incomplete static graph runs full suite; dynamic/runtime
    // loading is outside this deliberately bounded analyzer graph.
    return _full('Unable to build import graph.');
  }
}

typedef ProcessLauncher = Future<int> Function({
  required String executable,
  required List<String> arguments,
  required String workingDirectory,
});

typedef PlannedCommandListener = void Function({
  required String executable,
  required List<String> arguments,
  required String workingDirectory,
});

/// One GitHub Actions matrix row for a selected package test group.
class TestMatrixEntry {
  const new({
    required this.package,
    required this.shardIndex,
    required this.totalShards,
    required this.artifact,
    required this.shardMode,
    required this.paths,
  });

  final String package;
  final int shardIndex;
  final int totalShards;
  final String artifact;
  final String shardMode;
  final List<String> paths;

  Map<String, Object> toJson() => {
    'package': package,
    'shardIndex': shardIndex,
    'totalShards': totalShards,
    'artifact': artifact,
    'shardMode': shardMode,
    'paths': paths,
  };
}

/// Builds a GitHub Actions matrix without changing the selection manifest.
Future<Map<String, Object>> buildTestMatrix(
  SelectionResult selection, {
  required String rootPath,
  required String shardPackage,
  required int shardCount,
  TestTimingDatabase? timings,
}) async {
  if (shardCount < 1) {
    throw const FormatException('Shard count must be positive');
  }
  final normalizedShardPackage = _normalizePath(shardPackage);
  if (selection.mode == SelectionMode.none) {
    return const {'include': <Object>[]};
  }

  final groups = await _testGroups(selection, rootPath: rootPath);
  final entries = <TestMatrixEntry>[];
  for (final group in groups) {
    final packageTimings = timings?.packages[group.package.relativeRoot];
    final shouldTime =
        packageTimings != null &&
        packageTimings.isNotEmpty &&
        group.package.relativeRoot == normalizedShardPackage;
    final shards = shouldTime
        ? _weightedShards(group.paths, packageTimings, shardCount)
        : null;
    if (shards != null) {
      _validateTimedShards(group.paths, shards);
    }
    final totalShards =
        shards?.length ??
        (group.package.relativeRoot == normalizedShardPackage
            ? math.min(shardCount, group.paths.length)
            : 1);
    final artifactBase = _artifactBase(group.package.relativeRoot);
    for (var shardIndex = 0; shardIndex < totalShards; shardIndex++) {
      entries.add(
        TestMatrixEntry(
          package: group.package.relativeRoot,
          shardIndex: shardIndex,
          totalShards: totalShards,
          artifact: '$artifactBase-$shardIndex',
          shardMode: shards == null ? 'fixed' : 'timed',
          paths: shards?[shardIndex] ?? const [],
        ),
      );
    }
  }

  return {'include': entries.map((entry) => entry.toJson()).toList()};
}

void _validateTimedShards(List<String> expected, List<List<String>> shards) {
  final expectedPaths = expected.toSet();
  final actualPaths = shards.expand((shard) => shard).toList();
  final actualSet = actualPaths.toSet();
  if (actualPaths.length != expected.length ||
      actualSet.length != actualPaths.length ||
      !actualSet.containsAll(expectedPaths) ||
      !expectedPaths.containsAll(actualSet)) {
    throw const FormatException('Timed shards omit selected tests');
  }
}

List<List<String>> _weightedShards(
  List<String> paths,
  Map<String, TestTiming> timings,
  int shardCount,
) {
  final totalShards = math.min(shardCount, paths.length);
  if (totalShards < 1) return const [];
  final knownDurations =
      timings.values.map((timing) => timing.durationMs).toList()..sort();
  final fallbackDuration = _medianDuration(knownDurations);
  final weighted =
      [
        for (final path in paths)
          (
            path: path,
            durationMs: timings[path]?.durationMs ?? fallbackDuration,
          ),
      ]..sort((left, right) {
        final durationOrder = right.durationMs.compareTo(left.durationMs);

        return durationOrder == 0
            ? left.path.compareTo(right.path)
            : durationOrder;
      });
  final buckets = List.generate(totalShards, (_) => <String>[]);
  final loads = List.filled(totalShards, 0);
  for (final item in weighted) {
    var bucketIndex = 0;
    for (var index = 1; index < loads.length; index++) {
      if (loads[index] < loads[bucketIndex]) bucketIndex = index;
    }
    buckets[bucketIndex].add(item.path);
    loads[bucketIndex] += item.durationMs;
  }
  for (final bucket in buckets) {
    bucket.sort();
  }

  return buckets.map(List<String>.unmodifiable).toList(growable: false);
}

int _medianDuration(List<int> durations) {
  if (durations.isEmpty) return 1;
  final middle = durations.length ~/ 2;
  if (durations.length.isOdd) return durations[middle];

  return ((durations[middle - 1] + durations[middle]) / 2).round();
}

/// Contract entry point for running a selected result.
Future<int> runSelectedTests(
  SelectionResult selection, {
  required String rootPath,
  ProcessLauncher? launcher,
  void Function(String message)? onDiagnostic,
  void Function(String message)? onProgress,
  Duration progressInterval = const Duration(minutes: 1),
  PlannedCommandListener? onPlannedCommand,
  bool dryRun = false,
  String? packageRoot,
  int? totalShards,
  int? shardIndex,
  bool coverage = false,
  List<String>? testPaths,
  String? timingsDir,
}) async {
  if (selection.mode == SelectionMode.none) return 0;
  final reportDiagnostic = onDiagnostic ?? (message) => stderr.writeln(message);
  try {
    if (onProgress != null && progressInterval.inMicroseconds <= 0) {
      throw ArgumentError.value(
        progressInterval,
        'progressInterval',
        'Must be greater than zero',
      );
    }
    final groups = await _testGroups(selection, rootPath: rootPath);
    var selectedGroups = packageRoot == null
        ? groups
        : _singlePackageGroup(groups, packageRoot);
    if (testPaths != null) {
      if (totalShards != null || shardIndex != null) {
        throw const FormatException(
          'Explicit test paths cannot use shard options',
        );
      }
      if (selectedGroups.length != 1) {
        throw const FormatException('Explicit test paths require one package');
      }
      final group = selectedGroups.single;
      selectedGroups = [
        _TestGroup(
          group.package,
          await _validateSelectedPaths(group, testPaths),
        ),
      ];
    }
    final shard = _Shard.fromOptions(
      totalShards: testPaths == null ? totalShards : null,
      shardIndex: testPaths == null ? shardIndex : null,
    );
    if (shard.total > 1 && selectedGroups.length != 1) {
      throw const FormatException('Sharding requires one selected package');
    }
    if (timingsDir != null) {
      final _ = await Directory(timingsDir).create(recursive: true);
    }
    final launch = launcher ?? _launchProcess;
    var firstFailure = 0;
    for (var index = 0; index < selectedGroups.length; index += 2) {
      final batch = selectedGroups.skip(index).take(2).toList();
      final results = await Future.wait(
        batch.map((group) async {
          final groupIndex = selectedGroups.indexOf(group) + 1;
          final progressLabel =
              '${group.package.relativeRoot} ($groupIndex/${selectedGroups.length})';
          final command = _command(
            group,
            rootPath: rootPath,
            shard: shard,
            coverage: coverage,
            timingFile: timingsDir == null
                ? null
                : _timingFilePath(
                    timingsDir,
                    group,
                    selectedGroups.indexOf(group),
                  ),
          );
          if (timingsDir != null) {
            final base = _artifactBase(group.package.relativeRoot);
            final _ = await File('$timingsDir/command-$base.json')
                .writeAsString(
                  jsonEncode({
                    'package': group.package.relativeRoot,
                    'tool': group.package.flutter ? 'flutter' : 'dart',
                    'arguments': command.arguments,
                  }),
                );
          }
          var activeCommand = command;
          reportDiagnostic(
            'changed-test-selector: '
            '${_commandDiagnostic(group, activeCommand)}',
          );
          if (dryRun) {
            if (onPlannedCommand == null) {
              stdout.writeln(
                [command.executable, ...command.arguments].join(' '),
              );
            } else {
              onPlannedCommand(
                executable: command.executable,
                arguments: command.arguments,
                workingDirectory: group.package.absoluteRoot,
              );
            }

            return 0;
          }
          final stopwatch = Stopwatch()..start();
          Timer? progressTimer;
          if (onProgress != null) {
            onProgress('Starting tests for $progressLabel.');
            progressTimer = Timer.periodic(progressInterval, (_) {
              onProgress(
                'Tests still running for $progressLabel; elapsed '
                '${_formatElapsed(stopwatch.elapsed)}.',
              );
            });
          }
          try {
            final testExitCode = await launch(
              executable: command.executable,
              arguments: command.arguments,
              workingDirectory: group.package.absoluteRoot,
            );
            progressTimer?.cancel();
            onProgress?.call(
              'Finished tests for $progressLabel; elapsed '
              '${_formatElapsed(stopwatch.elapsed)}; exit code $testExitCode.',
            );
            if (testExitCode != 0 || !coverage) return testExitCode;

            final coverageCommand = _coverageCommand(group, rootPath: rootPath);
            if (coverageCommand == null) return 0;

            activeCommand = coverageCommand;
            reportDiagnostic(
              'changed-test-selector: '
              '${_commandDiagnostic(group, activeCommand)}',
            );

            return await launch(
              executable: activeCommand.executable,
              arguments: activeCommand.arguments,
              workingDirectory: group.package.absoluteRoot,
            );
          } on Object catch (error, stackTrace) {
            onProgress?.call(
              'Test command failed for $progressLabel; elapsed '
              '${_formatElapsed(stopwatch.elapsed)}.',
            );
            reportDiagnostic(
              'changed-test-selector: launch failed '
              '${_commandDiagnostic(group, activeCommand)} error=$error\n'
              'stackTrace: $stackTrace',
            );

            return 1;
          } finally {
            progressTimer?.cancel();
          }
        }),
      );
      for (final result in results) {
        if (result != 0 && firstFailure == 0) firstFailure = result;
      }
    }

    return firstFailure;
  } on Object catch (error) {
    reportDiagnostic('changed-test-selector: $error');

    return 2;
  }
}

String _formatElapsed(Duration elapsed) {
  final totalSeconds = elapsed.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final secondsLabel = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '${hours}h ${minutes}m ${secondsLabel}s';
  if (minutes > 0) return '${minutes}m ${secondsLabel}s';

  return '${totalSeconds}s';
}

Future<List<String>> _validateSelectedPaths(
  _TestGroup group,
  List<String> paths,
) async {
  if (paths.isEmpty || paths.toSet().length != paths.length) {
    throw const FormatException(
      'Explicit test paths must be unique and non-empty',
    );
  }
  final selected = group.paths.toSet();
  final validated = <String>[];
  for (final path in paths) {
    final normalized = await _validateTestPath(group.package, path);
    if (!selected.contains(normalized)) {
      throw FormatException('Test path is not selected: $path');
    }
    validated.add(normalized);
  }

  return validated;
}

Future<List<_TestGroup>> _testGroups(
  SelectionResult selection, {
  required String rootPath,
}) async {
  final packages = await _loadPackages(rootPath);
  final groups = <_TestGroup>[];
  if (selection.mode == SelectionMode.full) {
    for (final package in packages) {
      final paths = await _testFiles(package);
      if (paths.isNotEmpty) groups.add(_TestGroup(package, paths));
    }

    return groups;
  }

  for (final entry in selection.packages.entries) {
    final package = packages.firstWhere(
      (candidate) => candidate.relativeRoot == _normalizePath(entry.key),
      orElse: () => throw FormatException('Unknown package: ${entry.key}'),
    );
    final paths = <String>[];
    for (final path in entry.value) {
      paths.add(await _validateTestPath(package, path));
    }
    if (paths.isNotEmpty) groups.add(_TestGroup(package, paths));
  }

  return groups;
}

List<_TestGroup> _singlePackageGroup(
  List<_TestGroup> groups,
  String packageRoot,
) {
  final normalized = _normalizePath(packageRoot);
  final group = groups.where(
    (candidate) => candidate.package.relativeRoot == normalized,
  );
  if (group.length != 1) {
    throw FormatException('Package is not selected: $packageRoot');
  }

  return group.toList(growable: false);
}

String _artifactBase(String packageRoot) => packageRoot
    .replaceAll(RegExp('[^a-zA-Z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

Future<SelectionResult> selectRepository({
  required String rootPath,
  required String base,
  required String head,
  bool includeWorkingTree = false,
}) async {
  try {
    _validateRevision(base);
    _validateRevision(head);
    final diff = await _git(rootPath, [
      'diff',
      '--name-status',
      '--find-renames',
      '-z',
      if (includeWorkingTree) base else '$base...$head',
      if (includeWorkingTree) '--',
    ]);
    final changes = <ChangedFile>[...parseNameStatus(diff)];
    if (includeWorkingTree) {
      final untracked = await _git(rootPath, [
        'ls-files',
        '--others',
        '--exclude-standard',
        '-z',
      ]);
      changes.addAll(
        untracked
            .split('\u0000')
            .where((path) => path.isNotEmpty)
            .map(ChangedFile.added),
      );
    }

    final terminal = _terminalSelection(changes);
    if (terminal != null) return terminal;

    final packages = await _loadPackages(rootPath);
    final headSources = await _workspaceSources(packages);
    // Ponytail: Graph inputs are limited to package lib/test roots; skip
    // unrelated repository Dart files before loading base contents.
    final basePaths = await _git(rootPath, [
      'ls-tree',
      '-r',
      '-z',
      base,
      '--',
      for (final package in packages) ...[
        '${package.relativeRoot}/lib',
        '${package.relativeRoot}/test',
      ],
    ]);
    final baseSources = await _readBaseSources(rootPath, basePaths);

    return selectChangedTests(
      changes: changes,
      headSources: headSources,
      baseSources: baseSources,
      packageRoots: {
        for (final package in packages) package.name: package.relativeRoot,
      },
      serverpodPackageRoots: {
        for (final package in packages.where((package) => package.serverpod))
          package.relativeRoot,
      },
    );
  } on Object catch (error) {
    return _full('Repository snapshot failed: $error');
  }
}

Future<void> main(List<String> args) async {
  try {
    if (args.isEmpty) throw const FormatException('Command is required');
    final options = _options(args.skip(1));
    switch (args.firstOrNull) {
      case 'select':
        _checkOptions(options, const {'base', 'head', 'output', 'worktree'});
        final result = await selectRepository(
          rootPath: Directory.current.path,
          base: _requiredOption(options, 'base'),
          head: _requiredOption(options, 'head'),
          includeWorkingTree: options.containsKey('worktree'),
        );
        final _ = await File(_requiredOption(options, 'output'))
            .writeAsString(jsonEncode(result.toJson()));
        stderr.writeln('${result.mode.name}: ${result.reason}');
      case 'run':
        _checkOptions(options, const {
          'manifest',
          'dry-run',
          'package',
          'total-shards',
          'shard-index',
          'coverage',
          'paths-file',
          'timings-dir',
        });
        final result = SelectionResult.fromJson(
          jsonDecode(
            await File(_requiredOption(options, 'manifest')).readAsString(),
          ),
        );
        exitCode = await runSelectedTests(
          result,
          rootPath: Directory.current.path,
          dryRun: options.containsKey('dry-run'),
          packageRoot: options['package'],
          totalShards: _optionalInt(options, 'total-shards'),
          shardIndex: _optionalInt(options, 'shard-index'),
          coverage: options.containsKey('coverage'),
          testPaths: options['paths-file'] == null
              ? null
              : await _readPathsFile(options['paths-file']!),
          timingsDir: options['timings-dir'],
        );
      case 'matrix':
        _checkOptions(options, const {
          'manifest',
          'shard-package',
          'shard-count',
          'timings',
        });
        final result = SelectionResult.fromJson(
          jsonDecode(
            await File(_requiredOption(options, 'manifest')).readAsString(),
          ),
        );
        stdout.writeln(
          jsonEncode(
            await buildTestMatrix(
              result,
              rootPath: Directory.current.path,
              shardPackage: _requiredOption(options, 'shard-package'),
              shardCount: _requiredInt(options, 'shard-count'),
              timings: _loadFreshTimingDatabase(options['timings']),
            ),
          ),
        );
      case 'merge-timings':
        _checkOptions(options, const {'input-root', 'output', 'source-sha'});
        final database = await mergeTimingFiles(
          inputRoot: _requiredOption(options, 'input-root'),
          workspaceRoot: Directory.current.path,
          sourceSha: _requiredOption(options, 'source-sha'),
        );
        final output = File(_requiredOption(options, 'output'));
        final _ = await output.parent.create(recursive: true);
        final _ = await output.writeAsString(jsonEncode(database.toJson()));
      default:
        throw FormatException('Unknown command: ${args.firstOrNull}');
    }
  } on Object catch (error) {
    stderr.writeln('changed-test-selector: $error');
    exitCode = 2;
  }
}

Future<List<String>> _readPathsFile(String path) async {
  final value = jsonDecode(await File(path).readAsString());
  if (value is! List || value.any((path) => path is! String)) {
    throw const FormatException('Paths file must contain a string array');
  }

  return value.cast<String>();
}

TestTimingDatabase? _loadFreshTimingDatabase(String? path) {
  if (path == null || path.isEmpty) return null;
  try {
    final database = TestTimingDatabase.fromJson(
      jsonDecode(File(path).readAsStringSync()),
    );
    if (!database.isFresh) {
      stderr.writeln('changed-test-selector: ignoring stale timing database');

      return null;
    }
    if (database.packages.isEmpty) {
      stderr.writeln('changed-test-selector: ignoring empty timing database');

      return null;
    }

    return database;
  } on Object catch (error) {
    stderr.writeln('changed-test-selector: ignoring timing database: $error');

    return null;
  }
}

class _Package {
  new({
    required this.relativeRoot,
    required this.name,
    required this.flutter,
    required this.serverpod,
    required this.absoluteRoot,
  });
  final String relativeRoot;
  final String name;
  final bool flutter;
  final bool serverpod;
  final String absoluteRoot;
}

class _TestGroup {
  new(this.package, this.paths);
  final _Package package;
  final List<String> paths;
}

class _Shard {
  const new({required this.total, required this.index});

  factory fromOptions({int? totalShards, int? shardIndex}) {
    if (totalShards == null && shardIndex == null) {
      return const _Shard(total: 1, index: 0);
    }
    if (totalShards == null || shardIndex == null || totalShards < 1) {
      throw const FormatException('Both valid shard options are required');
    }
    if (shardIndex < 0 || shardIndex >= totalShards) {
      throw const FormatException('Shard index is outside the shard count');
    }

    return _Shard(total: totalShards, index: shardIndex);
  }

  final int total;
  final int index;
}

class _Command {
  new(this.executable, this.arguments);
  final String executable;
  final List<String> arguments;
}

String _commandDiagnostic(_TestGroup group, _Command command) =>
    'packageRoot=${group.package.relativeRoot} '
    'workingDirectory=${group.package.absoluteRoot} '
    'executable=${command.executable} '
    'arguments=${jsonEncode(command.arguments)}';

Future<List<_Package>> _loadPackages(String rootPath) async {
  final root = Directory(rootPath).absolute;
  final lines = await File('${root.path}/pubspec.yaml').readAsLines();
  final members = <String>[];
  var inWorkspace = false;
  for (final line in lines) {
    if (line == 'workspace:') {
      inWorkspace = true;
      continue;
    }
    if (!inWorkspace) continue;
    final match = RegExp(r'^  - (.+)$').firstMatch(line);
    if (match != null) {
      final memberPath = match.group(1);
      if (memberPath != null) {
        final _ = members.add(_normalizePath(memberPath.trim()));
      }
    } else if (line.trim().isNotEmpty && !line.startsWith(' ')) {
      break;
    }
  }
  if (members.isEmpty) throw const FormatException('Workspace list is empty');
  final packages = <_Package>[];
  for (final member in members) {
    final packageRoot = Directory('${root.path}/$member');
    final packageLines = await File('${packageRoot.path}/pubspec.yaml')
        .readAsLines();
    final nameLine = packageLines.firstWhere(
      (line) => RegExp(r'^name:\s*\S+').hasMatch(line),
      orElse: () => throw FormatException('Package name missing: $member'),
    );
    final name = RegExp(r'^name:\s*(\S+)').firstMatch(nameLine)?.group(1);
    if (name == null) {
      throw FormatException('Package name missing: $member');
    }
    packages.add(
      _Package(
        relativeRoot: member,
        name: name,
        flutter: packageLines.any(
          (line) => RegExp(r'^  flutter:\s*(#.*)?$').hasMatch(line),
        ),
        serverpod: File(
          '${packageRoot.path}/test/integration/'
          'test_tools/serverpod_test_tools.dart',
        ).existsSync(),
        absoluteRoot: packageRoot.absolute.path,
      ),
    );
  }

  return packages;
}

Future<Map<String, String>> _workspaceSources(List<_Package> packages) async {
  final sources = <String, String>{};
  for (final package in packages) {
    final root = Directory(package.absoluteRoot);
    if (!root.existsSync()) {
      throw FormatException(
        'Package directory missing: ${package.relativeRoot}',
      );
    }
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      sources['${package.relativeRoot}/'
          '${_relativePath(package.absoluteRoot, entity.path)}'] = await entity
          .readAsString();
    }
  }

  return sources;
}

Future<List<String>> _testFiles(_Package package) async {
  final directory = Directory('${package.absoluteRoot}/test');
  if (!directory.existsSync()) return const [];
  final paths = <String>[];
  await for (final entity in directory.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final relative = _relativePath(package.absoluteRoot, entity.path);
    if (_isTestEntrypoint(relative) &&
        _allowedTestPath(relative, package.serverpod)) {
      paths.add(relative);
    }
  }

  return paths..sort();
}

Future<String> _validateTestPath(_Package package, String path) async {
  if (path.isEmpty ||
      path.startsWith('/') ||
      path.startsWith('file:') ||
      path.contains(r'\')) {
    throw FormatException('Invalid selected test path: $path');
  }
  final relative = _normalizePath(path);
  if (!_isTestEntrypoint(relative) ||
      !_allowedTestPath(relative, package.serverpod)) {
    throw FormatException('Invalid selected test path: $path');
  }
  final file = File('${package.absoluteRoot}/$relative');
  if (!file.existsSync() || FileSystemEntity.isDirectorySync(file.path)) {
    throw FormatException('Selected test file is missing: $path');
  }
  final resolved = await file.resolveSymbolicLinks();
  final packageResolved = await Directory(package.absoluteRoot)
      .resolveSymbolicLinks();
  final root = packageResolved.endsWith(Platform.pathSeparator)
      ? packageResolved
      : '$packageResolved${Platform.pathSeparator}';
  if (!resolved.startsWith(root)) {
    throw FormatException('Selected test path escapes package: $path');
  }

  return relative;
}

bool _allowedTestPath(String path, bool serverpod) =>
    path.startsWith('test/') &&
    (!serverpod ||
        path.startsWith('test/features/') ||
        path.startsWith('test/migrations/'));

bool _isTestEntrypoint(String path) => path.endsWith('_test.dart');

_Command _command(
  _TestGroup group, {
  required String rootPath,
  required _Shard shard,
  required bool coverage,
  String? timingFile,
}) => _Command(
  _workspaceExecutable(rootPath, group.package.flutter ? 'flutter' : 'dart'),
  [
    'test',
    '--exclude-tags=integration,golden',
    if (group.package.relativeRoot == 'apps/auravibes_app')
      '--dart-define=AURAVIBES_SERVER_URL=https://example.com',
    if (coverage && group.package.flutter) '--coverage',
    if (coverage && !group.package.flutter) '--coverage=coverage',
    '--concurrency=${group.package.flutter ? 1 : 2}',
    '--timeout=30s',
    '--reporter=failures-only',
    if (timingFile != null) '--file-reporter=json:$timingFile',
    if (shard.total > 1) '--total-shards=${shard.total}',
    if (shard.total > 1) '--shard-index=${shard.index}',
    ...group.paths,
  ],
);

String _timingFilePath(String directory, _TestGroup group, int index) {
  final base = _artifactBase(group.package.relativeRoot);

  return '${Directory(directory).absolute.path}/$base-$index.json';
}

_Command? _coverageCommand(_TestGroup group, {required String rootPath}) {
  if (group.package.flutter) return null;

  return _Command(_workspaceExecutable(rootPath, 'dart'), [
    'run',
    'coverage:format_coverage',
    '--lcov',
    '--in=coverage',
    '--out=coverage/lcov.info',
    '--report-on=lib',
  ]);
}

String _workspaceExecutable(String rootPath, String name) {
  final names = Platform.isWindows ? ['$name.bat', '$name.exe'] : [name];
  final root = Directory(rootPath);
  for (final candidate in names) {
    final file = File.fromUri(
      root.uri.resolve('.fvm/flutter_sdk/bin/$candidate'),
    );
    if (file.existsSync()) return file.path;
  }

  return name;
}

Future<int> _launchProcess({
  required String executable,
  required List<String> arguments,
  required String workingDirectory,
}) async {
  final result = await Process.run(
    executable,
    arguments,
    workingDirectory: workingDirectory,
  );
  if (result.stdout.toString().isNotEmpty) stdout.write(result.stdout);
  if (result.stderr.toString().isNotEmpty) stderr.write(result.stderr);

  return result.exitCode;
}

/// Merges JSON reporter streams into package-relative test timings.
Map<String, Map<String, TestTiming>> mergeTimingReports(
  Iterable<String> reports, {
  required Map<String, String> packageRoots,
}) {
  final aggregates = <String, Map<String, _TimingAggregate>>{};
  for (final report in reports) {
    final starts = <int, _StartedTiming>{};
    final reportDurations = <String, Map<String, int>>{};
    for (final line in report.split('\n')) {
      if (line.trim().isEmpty) continue;
      Object? decoded;
      try {
        decoded = jsonDecode(line);
      } on FormatException {
        continue;
      }
      if (decoded is! Map || decoded['type'] is! String) continue;
      final eventTimeValue = decoded['time'];
      if (eventTimeValue is! num) continue;
      final eventTime = eventTimeValue.toInt();
      switch (decoded['type']) {
        case 'testStart':
          final test = decoded['test'];
          final idValue = test is Map ? test['id'] : null;
          final id = idValue is num ? idValue.toInt() : null;
          final path = test is Map
              ? _timingPath(test.cast<String, Object?>(), packageRoots)
              : null;
          if (id != null && path != null) {
            starts[id] = _StartedTiming(
              package: path.package,
              path: path.path,
              time: eventTime,
            );
          }
        case 'testDone':
          final idValue = decoded['testID'];
          final id = idValue is num ? idValue.toInt() : null;
          final start = id == null ? null : starts.remove(id);
          if (start == null || eventTime <= start.time) continue;
          final package = reportDurations.putIfAbsent(
            start.package,
            () => <String, int>{},
          );
          final duration = eventTime - start.time;
          package[start.path] = (package[start.path] ?? 0) + duration;
      }
    }
    for (final packageEntry in reportDurations.entries) {
      final package = aggregates.putIfAbsent(
        packageEntry.key,
        () => <String, _TimingAggregate>{},
      );
      for (final timingEntry in packageEntry.value.entries) {
        final aggregate = package.putIfAbsent(
          timingEntry.key,
          _TimingAggregate.new,
        );
        aggregate
          ..durationMs += timingEntry.value
          ..sampleCount = aggregate.sampleCount + 1;
      }
    }
  }

  return {
    for (final packageEntry in aggregates.entries)
      packageEntry.key: {
        for (final timingEntry in packageEntry.value.entries)
          timingEntry.key: TestTiming(
            durationMs:
                (timingEntry.value.durationMs / timingEntry.value.sampleCount)
                    .round(),
            sampleCount: timingEntry.value.sampleCount,
          ),
      },
  };
}

Future<TestTimingDatabase> mergeTimingFiles({
  required String inputRoot,
  required String workspaceRoot,
  required String sourceSha,
}) async {
  final packages = await _loadPackages(workspaceRoot);
  final reports = <String>[];
  final directory = Directory(inputRoot);
  if (directory.existsSync()) {
    await for (final entity in directory.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('.json')) {
        reports.add(await entity.readAsString());
      }
    }
  }
  final timings = mergeTimingReports(
    reports,
    packageRoots: {
      for (final package in packages)
        package.relativeRoot: package.absoluteRoot,
    },
  );

  return TestTimingDatabase(
    generatedAt: DateTime.now().toUtc(),
    sourceSha: sourceSha,
    packages: timings,
  );
}

class _StartedTiming {
  const new({required this.package, required this.path, required this.time});

  final String package;
  final String path;
  final int time;
}

class _TimingAggregate {
  int durationMs = 0;
  int sampleCount = 0;
}

({String package, String path})? _timingPath(
  Map<String, Object?> test,
  Map<String, String> packageRoots,
) {
  for (final key in ['root_url', 'url']) {
    final raw = test[key];
    if (raw is! String) continue;
    final path = _filePathFromUri(raw);
    if (path == null) continue;
    final normalizedPath = path.replaceAll(r'\', '/');
    for (final entry in packageRoots.entries) {
      final normalizedRoot = entry.value.replaceAll(r'\', '/');
      final prefix = normalizedRoot.endsWith('/')
          ? normalizedRoot
          : '$normalizedRoot/';
      final relative = normalizedPath.startsWith(prefix)
          ? normalizedPath._slice(prefix.length)
          : _timingRelativePath(normalizedPath, entry.key);
      if (relative == null) continue;
      if (_isTestEntrypoint(relative) && relative.startsWith('test/')) {
        return (package: entry.key, path: relative);
      }
    }
  }

  return null;
}

String? _timingRelativePath(String path, String packageRoot) {
  final marker = '/$packageRoot/';
  final markerIndex = path.lastIndexOf(marker);
  if (markerIndex < 0) return null;

  return path._slice(markerIndex + marker.length);
}

String? _filePathFromUri(String value) {
  try {
    final uri = Uri.parse(value);
    if (uri.scheme == 'file') return uri.toFilePath();
    if (uri.scheme.isEmpty) return value;
  } on FormatException {
    return null;
  }

  return null;
}

Future<Map<String, String>> _readBaseSources(
  String rootPath,
  String tree,
) async {
  final blobs = <String, String>{};
  for (final entry in tree.split('\u0000')) {
    if (!entry.endsWith('.dart')) continue;
    final tab = entry.indexOf('\t');
    final id = entry._slice(0, tab).split(' ').last;
    blobs[_normalizePath(entry._slice(tab + 1))] = id;
  }
  if (blobs.isEmpty) return {};

  const arguments = ['cat-file', '--batch'];
  final process = await Process.start(
    'git',
    arguments,
    workingDirectory: rootPath,
  );
  final buffer = BytesBuilder(copy: false);
  final output = process.stdout.forEach(buffer.add);
  final errors = process.stderr.transform(systemEncoding.decoder).join();
  blobs.values.forEach(process.stdin.writeln);
  final _ = await process.stdin.close();
  await output;
  final message = await errors;
  if (await process.exitCode != 0) throw FormatException(message);
  final bytes = buffer.takeBytes();

  // Git frames each blob with a header and a byte count, not a character count.
  final sources = <String, String>{};
  var offset = 0;
  for (final entry in blobs.entries) {
    final end = bytes.indexOf(10, offset);
    final header = ascii.decoder.convert(bytes, offset, end).split(' ');
    if (header.length != 3 ||
        header.firstOrNull != entry.value ||
        header[1] != 'blob') {
      throw const FormatException('Unexpected Git batch header');
    }
    offset = end + 1;
    final next = offset + int.parse(header.last);
    if (bytes[next] != 10) throw const FormatException('Invalid blob boundary');
    sources[entry.key] = utf8.decoder.convert(bytes, offset, next);
    offset = next + 1;
  }

  return sources;
}

Future<String> _git(String rootPath, List<String> arguments) async {
  final result = await Process.run(
    'git',
    arguments,
    workingDirectory: rootPath,
  );
  if (result.exitCode != 0) {
    throw FormatException(result.stderr.toString().trim());
  }

  return result.stdout.toString();
}

void _validateRevision(String revision) {
  if (revision.isEmpty ||
      revision.startsWith('-') ||
      revision.contains('\u0000')) {
    throw const FormatException('Invalid Git revision');
  }
}

Map<String, String> _options(Iterable<String> arguments) {
  final options = <String, String>{};
  final values = arguments.toList();
  for (var index = 0; index < values.length; index++) {
    final argument = values[index];
    if (argument == '--dry-run' ||
        argument == '--coverage' ||
        argument == '--worktree') {
      options[argument._slice(2)] = '';
    } else if (argument.startsWith('--') && index + 1 < values.length) {
      options[argument._slice(2)] = values[++index];
    } else {
      throw FormatException('Invalid argument: $argument');
    }
  }

  return options;
}

void _checkOptions(Map<String, String> options, Set<String> allowed) {
  final unknown = options.keys.where((key) => !allowed.contains(key));
  if (unknown.isNotEmpty) {
    throw FormatException('Invalid option: --${unknown.firstOrNull}');
  }
}

String _requiredOption(Map<String, String> options, String key) {
  final value = options[key];
  if (value == null || value.isEmpty) {
    throw FormatException('--$key is required');
  }

  return value;
}

int _requiredInt(Map<String, String> options, String key) {
  final value = int.tryParse(_requiredOption(options, key));
  if (value == null) throw FormatException('Invalid option: --$key');

  return value;
}

int? _optionalInt(Map<String, String> options, String key) {
  final value = options[key];
  if (value == null) return null;
  final parsed = int.tryParse(value);
  if (parsed == null) throw FormatException('Invalid option: --$key');

  return parsed;
}

String _relativePath(String root, String path) {
  final prefix = root.endsWith(Platform.pathSeparator)
      ? root
      : '$root${Platform.pathSeparator}';

  return path.startsWith(prefix)
      ? path._slice(prefix.length).replaceAll(Platform.pathSeparator, '/')
      : path.replaceAll(Platform.pathSeparator, '/');
}

SelectionResult _full(String reason) =>
    SelectionResult(mode: .full, packages: const {}, reason: reason);

bool _hasOpaqueRuntimeChange(
  List<ChangedFile> changes,
  Map<String, String> packageRoots, {
  required Map<String, String> headSources,
  required Map<String, String> baseSources,
}) {
  final productionRoots = <String>{};
  for (final change in changes) {
    for (final path in [change.oldPath, change.newPath]) {
      if (path == null) continue;
      final normalized = _normalizePath(path);
      for (final root in packageRoots.values) {
        if (normalized.startsWith('$root/lib/')) {
          final _ = productionRoots.add(root);
        }
      }
    }
  }
  if (productionRoots.isEmpty) return false;

  for (final sources in [headSources, baseSources]) {
    for (final entry in sources.entries) {
      final path = _normalizePath(entry.key);
      if (productionRoots.any((root) => path.startsWith('$root/')) &&
          _containsOpaqueRuntimeMarker(entry.value)) {
        return true;
      }
    }
  }

  return false;
}

bool _containsOpaqueRuntimeMarker(String source) =>
    // Ponytail: This finite marker list bounds known opaque runtimes; unknown
    // dynamic/reflection behavior remains residual risk until explicit marker
    // coverage is added.
    RegExp('''['"]dart:(?:ffi|mirrors|js|js_util|html)['"]''')
        .hasMatch(source) ||
    RegExp(r'\bDynamicLibrary\b').hasMatch(source) ||
    RegExp(r'\bIsolate\s*\.\s*(?:spawnUri|resolvePackageUri)\b')
        .hasMatch(source) ||
    RegExp(r'''@pragma\s*\(\s*['"]vm:entry-point['"]''').hasMatch(source);

Map<String, String> _normalizeSources(Map<String, String> sources) {
  final normalized = <String, String>{};
  for (final entry in sources.entries) {
    final path = _normalizePath(entry.key);
    if (normalized.containsKey(path)) {
      throw const FormatException('Duplicate normalized source path');
    }
    normalized[path] = entry.value;
  }

  return normalized;
}

Map<String, Set<String>> _buildReverseGraph(
  Map<String, String> sources,
  Map<String, String> packageRoots,
) {
  final normalizedSources = _normalizeSources(sources);
  final availableSources = normalizedSources;
  final roots = <String, String>{
    for (final entry in packageRoots.entries)
      entry.key: _normalizePath(entry.value),
  };
  final reverse = <String, Set<String>>{
    for (final path in availableSources.keys) path: <String>{},
  };

  for (final entry in normalizedSources.entries) {
    if (!entry.key.endsWith('.dart')) continue;
    final parsed = parseString(
      content: entry.value,
      path: entry.key,
      throwIfDiagnostics: false,
    );
    if (parsed.errors.isNotEmpty) {
      throw const FormatException('Dart parse failure');
    }
    for (final directive in parsed.unit.directives) {
      final uris = _directiveUris(directive);
      for (final uri in uris) {
        final target = _resolveUri(uri, entry.key, availableSources, roots);
        if (target == null) continue;
        if (!availableSources.containsKey(target)) {
          throw FormatException('Unresolved workspace URI: $uri');
        }
        final _ = reverse[target]!.add(entry.key);
      }
    }
  }

  return reverse;
}

Iterable<String> _directiveUris(Directive directive) sync* {
  if (directive is ImportDirective) {
    yield* _namespaceUris(directive.uri.stringValue, directive.configurations);
  } else if (directive is ExportDirective) {
    yield* _namespaceUris(directive.uri.stringValue, directive.configurations);
  } else if (directive is PartDirective) {
    final uri = directive.uri.stringValue;
    if (uri != null) yield uri;
  }
}

Iterable<String> _namespaceUris(
  String? main,
  Iterable<Configuration> configurations,
) sync* {
  if (main != null) yield main;
  for (final configuration in configurations) {
    final uri = configuration.uri.stringValue;
    if (uri != null) yield uri;
  }
}

String? _resolveUri(
  String uri,
  String importer,
  Map<String, String> sources,
  Map<String, String> packageRoots,
) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:')) {
    final remainder = uri._slice('package:'.length);
    final slash = remainder.indexOf('/');
    if (slash <= 0) throw const FormatException('Malformed package URI');
    final package = remainder._slice(0, slash);
    final root = packageRoots[package];
    if (root == null) return null;
    final target = _normalizePath(
      '$root/lib/${remainder._slice(slash + 1)}',
      allowParent: true,
    );
    final libRoot = '$root/lib';
    if (target != libRoot && !target.startsWith('$libRoot/')) {
      throw FormatException('Package URI escapes lib root: $uri');
    }
    if (!sources.containsKey(target)) {
      throw FormatException('Unresolved workspace URI: $uri');
    }

    return target;
  }
  if (uri.contains(':')) return null;
  final slash = importer.lastIndexOf('/');
  final directory = slash < 0 ? '' : importer._slice(0, slash);
  final target = _normalizePath(
    directory.isEmpty ? uri : '$directory/$uri',
    allowParent: true,
  );
  if (!sources.containsKey(target)) {
    throw FormatException('Unresolved relative URI: $uri');
  }

  return target;
}

Map<String, Set<String>> _mergeGraphs(
  Map<String, Set<String>> first,
  Map<String, Set<String>> second,
) {
  final merged = <String, Set<String>>{};
  for (final graph in [first, second]) {
    for (final entry in graph.entries) {
      merged.putIfAbsent(entry.key, () => <String>{}).addAll(entry.value);
    }
  }

  return merged;
}

Set<String> _currentTestCandidates(
  Map<String, String> sources,
  Map<String, String> packageRoots, {
  required Set<String> serverpodPackageRoots,
}) {
  final candidates = <String>{};
  for (final path in sources.keys.map(_normalizePath)) {
    final root = _packageRootFor(path, packageRoots.values);
    if (root != null &&
        _isCandidateTest(
          path,
          root,
          serverpod: serverpodPackageRoots.contains(root),
        )) {
      final _ = candidates.add(path);
    }
  }

  return candidates;
}

bool _isCandidateTest(String path, String root, {required bool serverpod}) {
  final prefix = '$root/test/';
  if (!path.startsWith(prefix) || !_isTestEntrypoint(path)) return false;
  final relative = path._slice(root.length + 1);
  if (relative.startsWith('test/integration/')) return false;
  if (serverpod) {
    return relative.startsWith('test/features/') ||
        relative.startsWith('test/migrations/');
  }

  return true;
}

void _addReverseClosure(
  String changed,
  Map<String, Set<String>> reverse,
  Set<String> selected,
  Set<String> candidates,
) {
  final visited = <String>{};
  final queue = <String>[changed];
  var queueIndex = 0;
  while (queueIndex < queue.length) {
    final path = queue[queueIndex++];
    if (!visited.add(path)) continue;
    if (candidates.contains(path)) {
      final _ = selected.add(path);
    }
    for (final dependent in reverse[path] ?? const <String>{}) {
      if (!visited.contains(dependent)) queue.add(dependent);
    }
  }
}

bool _isSupportedDartPath(String path, Iterable<String> roots) {
  if (!path.endsWith('.dart')) return false;

  return roots.any(
    (root) => path.startsWith('$root/lib/') || path.startsWith('$root/test/'),
  );
}

String? _packageRootFor(String path, Iterable<String> roots) {
  final matches = roots.where((root) => path.startsWith('$root/test/')).toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  return matches.firstOrNull;
}

String _normalizePath(String path, {bool allowParent = false}) {
  final normalized = path.replaceAll(r'\', '/');
  if (normalized.startsWith('/') ||
      RegExp('^[A-Za-z]:/').hasMatch(normalized)) {
    throw const FormatException('Absolute path is not repository-relative');
  }
  final parts = <String>[];
  for (final part in normalized.split('/')) {
    if (part.isEmpty || part == '.') continue;
    if (part == '..') {
      if (!allowParent || parts.isEmpty) {
        throw const FormatException('Path escapes repository root');
      }
      final _ = parts.removeLast();
      continue;
    }
    parts.add(part);
  }
  if (parts.isEmpty) throw const FormatException('Empty repository path');

  return parts.join('/');
}

bool _isDocumentation(String path) {
  final file = path.split('/').last.toLowerCase();

  return file.endsWith('.md') ||
      file.endsWith('.mdx') ||
      file == 'readme' ||
      file == 'changelog' ||
      file == 'changelog.md' ||
      file == 'license' ||
      file == 'license.md';
}

bool _isNonExecutablePath(String path) =>
    _isDocumentation(path) ||
    (path.startsWith('docs/audits/') && path.toLowerCase().endsWith('.json')) ||
    _isSkillMetadataPath(path) ||
    path.startsWith('.pi/') ||
    path == 'sonar-project.properties' ||
    _isRoutedNonExecutableInput(path) ||
    _isDockerValidationPath(path);

const _staticAssetSuffixes = {
  '.aac',
  '.avif',
  '.bmp',
  '.gif',
  '.ico',
  '.jpeg',
  '.jpg',
  '.mp3',
  '.mp4',
  '.ogg',
  '.otf',
  '.png',
  '.svg',
  '.ttf',
  '.wav',
  '.webm',
  '.webp',
  '.woff',
  '.woff2',
};

bool _isStaticAssetPath(String path) {
  final normalized = path.toLowerCase();

  return _staticAssetSuffixes.any(normalized.endsWith);
}

bool _isAssetDirectoryPath(String path) =>
    path.startsWith('assets/') || path.contains('/assets/');

bool _isAppNativePlatformPath(String path) {
  final parts = path.split('/');

  return parts.length > 2 &&
      parts.firstOrNull == 'apps' &&
      parts[1] == 'auravibes_app' &&
      const {
        'android',
        'ios',
        'linux',
        'macos',
        'web',
        'windows',
      }.contains(parts[2]);
}

bool _isDockerValidationPath(String path) {
  final filename = path.split('/').last;

  return filename == '.dockerignore' ||
      filename.startsWith('Dockerfile') ||
      filename.endsWith('.Dockerfile') ||
      (filename.endsWith('.yml') || filename.endsWith('.yaml')) &&
          (filename.startsWith('compose') ||
              filename.startsWith('docker-compose')) ||
      const {
        'scripts/start_server.sh',
        'scripts/stop_server.sh',
        'scripts/serverpod_worktree_env.sh',
      }.contains(path);
}

bool _isRoutedNonExecutableInput(String path) {
  final normalized = path.replaceAll(r'\', '/');
  if (_isAppNativePlatformPath(normalized)) return true;
  if (!_isStaticAssetPath(normalized)) return false;

  final parts = normalized.split('/');
  final isDocumentationAsset =
      normalized.startsWith('doc/') || normalized.startsWith('docs/');
  final isGoldenAsset =
      (normalized.startsWith('apps/auravibes_app/test/') ||
          normalized.startsWith('packages/auravibes_ui/test/')) &&
      (parts.contains('golden') ||
          parts.contains('goldens') ||
          parts.last.toLowerCase().contains('golden'));

  return isDocumentationAsset ||
      _isAssetDirectoryPath(normalized) ||
      isGoldenAsset;
}

bool _isSkillMetadataPath(String path) {
  if (!path.startsWith('.agents/skills/')) return false;
  final filename = path.split('/').last.toLowerCase();

  return filename.endsWith('.mdx') || path.endsWith('/evals/evals.json');
}

bool _isGlobal(String path) {
  final normalized = path.replaceAll(r'\', '/');
  final file = normalized.split('/').last;

  return normalized.startsWith('.github/') ||
      normalized.startsWith('.fvm/') ||
      normalized == '.fvmrc' ||
      normalized == 'pubspec.yaml' ||
      normalized.endsWith('/pubspec.yaml') ||
      normalized == 'pubspec.lock' ||
      normalized.endsWith('/pubspec.lock') ||
      normalized.endsWith('/analysis_options.yaml') ||
      normalized == 'analysis_options.yaml' ||
      normalized == 'dart_dependency_validator.yaml' ||
      normalized == 'melos.yaml' ||
      normalized == 'build.yaml' ||
      normalized.startsWith('tool/') ||
      file.endsWith('.g.dart') ||
      file.endsWith('.freezed.dart') ||
      file.endsWith('locale_keys.dart') ||
      normalized.contains('/generated/') ||
      file.endsWith('drift_worker.js') ||
      (_isAssetDirectoryPath(normalized) && !_isStaticAssetPath(normalized)) ||
      normalized.startsWith('android/') ||
      normalized.startsWith('ios/') ||
      normalized.startsWith('macos/') ||
      normalized.startsWith('windows/') ||
      normalized.startsWith('linux/') ||
      normalized.startsWith('web/');
}

bool _isValidChangedFile(ChangedFile change) => switch (change.status) {
  'added' => change.oldPath == null && change.newPath != null,
  'modified' =>
    change.oldPath != null &&
        change.newPath != null &&
        change.oldPath == change.newPath,
  'deleted' => change.oldPath != null && change.newPath == null,
  'renamed' => change.oldPath != null && change.newPath != null,
  _ => false,
};
