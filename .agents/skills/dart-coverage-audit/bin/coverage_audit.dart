import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

class FileCoverage {
  FileCoverage(this.path, this.hits, this.found);

  final String path;
  int hits;
  int found;

  double get percent => hits / found * 100;

  Map<String, Object> toJson() => {
    'path': path,
    'hits': hits,
    'found': found,
    'percent': percent,
  };
}

List<FileCoverage> parseLcov(String path) {
  final file = File(path);
  if (!file.existsSync()) throw FormatException('LCOV file not found: $path');
  final List<String> lines;
  try {
    lines = file.readAsLinesSync();
  } on FileSystemException {
    throw FormatException('Unable to read LCOV file: $path');
  } on FormatException {
    throw const FormatException('Unable to read LCOV file: invalid UTF-8');
  }

  final records = <String, FileCoverage>{};
  String? currentFile;
  var hits = 0;
  var found = 0;
  void flush() {
    if (currentFile != null && found > 0) {
      final record = records.putIfAbsent(
        currentFile!,
        () => FileCoverage(currentFile!, 0, 0),
      );
      record.hits += hits;
      record.found += found;
    }
    currentFile = null;
    hits = 0;
    found = 0;
  }

  for (final raw in lines) {
    final line = raw.trim();
    if (line.startsWith('SF:')) {
      flush();
      currentFile = line.substring(3);
    } else if (line.startsWith('DA:')) {
      final parts = line.substring(3).split(',');
      if (parts.length < 2) throw FormatException('Malformed DA entry: $line');
      final count = int.tryParse(parts[1].trim());
      if (count == null)
        throw const FormatException('Invalid DA entry in LCOV file');
      found++;
      if (count > 0) hits++;
    } else if (line == 'end_of_record') {
      flush();
    }
  }
  flush();
  if (records.isEmpty) {
    throw const FormatException('No file coverage records found in LCOV file');
  }
  return records.values.toList();
}

String formatFileLine(FileCoverage item) =>
    '${item.percent.toStringAsFixed(2).padLeft(6)}%\t'
    '${item.hits.toString().padLeft(4)}/${item.found.toString().padRight(4)}\t'
    '${item.path}';

void main(List<String> arguments) {
  try {
    exitCode = run(arguments);
  } on FormatException catch (error) {
    stderr.writeln('error: ${error.message}');
    exitCode = 2;
  }
}

int run(List<String> arguments) {
  final options = <String, String>{
    'lcov': 'coverage/lcov.info',
    'threshold': '60',
    'top': '20',
    'min-lines': '1',
    'json-out': '',
  };
  const switches = {'exclude-generated', 'fail-if-any-below-threshold'};
  const values = {
    'lcov',
    'threshold',
    'top',
    'min-lines',
    'json-out',
    'fail-under-overall',
  };
  final enabled = <String>{};
  for (var i = 0; i < arguments.length; i++) {
    final arg = arguments[i];
    if (arg == '--help' || arg == '-h') {
      stdout.writeln(
        'Report low-coverage Dart/Flutter files from lcov.info\n'
        'Options: --lcov PATH --threshold NUMBER --top NUMBER '
        '--exclude-generated --min-lines NUMBER --json-out PATH '
        '--fail-under-overall NUMBER --fail-if-any-below-threshold',
      );
      return 0;
    }
    if (!arg.startsWith('--'))
      throw FormatException('unrecognized argument: $arg');
    final equals = arg.indexOf('=');
    final name = arg.substring(2, equals < 0 ? null : equals);
    if (switches.contains(name) && equals < 0) {
      enabled.add(name);
    } else if (values.contains(name)) {
      if (equals >= 0) {
        options[name] = arg.substring(equals + 1);
      } else if (i + 1 < arguments.length &&
          !arguments[i + 1].startsWith('--')) {
        options[name] = arguments[++i];
      } else {
        throw FormatException('argument --$name: expected one argument');
      }
    } else {
      throw FormatException('unrecognized argument: $arg');
    }
  }
  final top = int.tryParse(options['top']!);
  final minLines = int.tryParse(options['min-lines']!);
  final threshold = double.tryParse(options['threshold']!);
  final overallLimit = options.containsKey('fail-under-overall')
      ? double.tryParse(options['fail-under-overall']!)
      : null;
  if (top == null || top < 1) throw const FormatException('--top must be >= 1');
  if (minLines == null || minLines < 1) {
    throw const FormatException('--min-lines must be >= 1');
  }
  if (threshold == null ||
      threshold.isNaN ||
      threshold < 0 ||
      threshold > 100) {
    throw const FormatException('--threshold must be between 0 and 100');
  }
  if (options.containsKey('fail-under-overall') &&
      (overallLimit == null ||
          overallLimit.isNaN ||
          overallLimit < 0 ||
          overallLimit > 100)) {
    throw const FormatException(
      '--fail-under-overall must be between 0 and 100',
    );
  }

  const generated = ['.g.dart', '.freezed.dart', '.mocks.dart'];
  final filtered = parseLcov(options['lcov']!)
      .where(
        (item) =>
            item.found >= minLines &&
            (!enabled.contains('exclude-generated') ||
                !generated.any(item.path.endsWith)),
      )
      .toList();
  if (filtered.isEmpty)
    throw const FormatException('no files remain after filters');
  final order = {for (var i = 0; i < filtered.length; i++) filtered[i]: i};
  filtered.sort((a, b) {
    final comparison = a.percent.compareTo(b.percent);
    return comparison == 0 ? order[a]!.compareTo(order[b]!) : comparison;
  });
  final totalHits = filtered.fold<int>(0, (sum, item) => sum + item.hits);
  final totalFound = filtered.fold<int>(0, (sum, item) => sum + item.found);
  final overall = totalHits / totalFound * 100;
  final below = filtered.where((item) => item.percent < threshold).toList();
  final lowest = filtered.take(top).toList();
  stdout.writeln(
    'OVERALL ${overall.toStringAsFixed(2)}% ($totalHits/$totalFound)',
  );
  stdout.writeln('FILES ${filtered.length}');
  stdout.writeln('THRESHOLD ${threshold.toStringAsFixed(2)}%');
  stdout.writeln('BELOW_THRESHOLD ${below.length}\n');
  stdout.writeln('LOWEST_${math.min(top, filtered.length)}');
  for (final item in lowest) {
    stdout.writeln(formatFileLine(item));
  }
  if (below.isNotEmpty) {
    stdout.writeln('\nFILES_BELOW_${threshold.toStringAsFixed(2)}');
    for (final item in below) {
      stdout.writeln(formatFileLine(item));
    }
  }

  if (options['json-out']!.isNotEmpty) {
    final output = File(options['json-out']!);
    final payload = {
      'schema_version': 1,
      'overall_percent': double.parse(overall.toStringAsFixed(4)),
      'total_hits': totalHits,
      'total_found': totalFound,
      'file_count': filtered.length,
      'threshold': threshold,
      'below_threshold_count': below.length,
      'lowest_files': lowest.map((item) => item.toJson()).toList(),
      'below_threshold_files': below.map((item) => item.toJson()).toList(),
      'filters': {
        'exclude_generated': enabled.contains('exclude-generated'),
        'min_lines': minLines,
      },
    };
    try {
      output.parent.createSync(recursive: true);
      output.writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(payload),
      );
    } on FileSystemException catch (error) {
      stderr.writeln('error: could not write JSON report: $error');
      return 2;
    }
  }
  var failed = false;
  if (overallLimit != null && overall < overallLimit) {
    stderr.writeln(
      'GATE_FAIL overall ${overall.toStringAsFixed(2)}% < ${overallLimit.toStringAsFixed(2)}%',
    );
    failed = true;
  }
  if (enabled.contains('fail-if-any-below-threshold') && below.isNotEmpty) {
    stderr.writeln(
      'GATE_FAIL ${below.length} files below ${threshold.toStringAsFixed(2)}%',
    );
    failed = true;
  }
  return failed ? 1 : 0;
}
