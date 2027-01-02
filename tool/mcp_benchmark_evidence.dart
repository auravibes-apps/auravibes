import 'dart:convert';
import 'dart:io';

const _environmentKeys = [
  'GITHUB_SHA',
  'GITHUB_REF',
  'GITHUB_WORKFLOW_SHA',
  'GITHUB_EVENT_NAME',
  'GITHUB_RUN_ID',
  'GITHUB_RUN_ATTEMPT',
  'RUNNER_OS',
  'RUNNER_ARCH',
];
const _encoder = JsonEncoder.withIndent('  ');

void main(List<String> args) {
  final output = Directory(Platform.environment['BASELINE_OUTPUT']!)
    ..createSync(recursive: true);
  if (args.length == 1 && args.single == 'environment') {
    final environment = {
      for (final key in _environmentKeys) key: Platform.environment[key],
    };
    File('${output.path}/environment.json')
        .writeAsStringSync('${_encoder.convert(environment)}\n');
    return;
  }
  if (args.length != 1 || args.single != 'validate') {
    stderr.writeln(
      'Usage: dart mcp_benchmark_evidence.dart environment|validate',
    );
    exitCode = 1;
    return;
  }
  final errors = validate(
    output,
    Platform.environment['AURAVIBES_MCP_BENCHMARK_REVISION']!,
  );
  final report = {
    'valid': errors.isEmpty,
    'errors': errors,
    'artifactUploadStatus': 'verify_from_workflow_run',
  };
  File('${output.path}/validation.json')
      .writeAsStringSync('${_encoder.convert(report)}\n');
  errors.forEach(stderr.writeln);
  if (errors.isNotEmpty) exitCode = 1;
}

List<String> validate(Directory output, String revision) {
  File file(String name) => File('${output.path}/$name');
  bool hasContent(String name) =>
      file(name).existsSync() &&
      file(name).readAsStringSync().trim().isNotEmpty;
  bool isZero(String name) =>
      file(name).existsSync() && file(name).readAsStringSync().trim() == '0';
  final errors = <String>[];
  for (final name in [
    'revision.txt',
    'runner.txt',
    'environment.json',
    'flutter-version.json',
    'correctness.log',
  ]) {
    if (!hasContent(name)) {
      errors.add('Missing capture provenance or log: $name');
    }
  }
  if (file('revision.txt').existsSync() &&
      file('revision.txt').readAsStringSync().trim() != revision) {
    errors.add('Checked-out revision differs from dispatched commit');
  }
  if (!isZero('correctness-status.txt')) {
    errors.add('Focused correctness checks did not pass');
  }
  final expected = <(Object?, Object?, Object?)>{
    for (final backend in ['sqlite-memory', 'sqlite-background-file'])
      for (final size in [10, 100, 1000])
        for (final percent in [0, 10, 100])
          (backend, size, size * percent ~/ 100),
  };
  for (var process = 1; process <= 5; process++) {
    final label = 'baseline-$process';
    final log = file('$label.log');
    final records = <String>[];
    if (log.existsSync()) {
      for (final line in log.readAsLinesSync()) {
        final start = line.indexOf('{"workload":"mcp_catalog_refresh"');
        if (start >= 0) records.add(line.substring(start));
      }
    }
    file('$label.jsonl')
        .writeAsStringSync(records.map((record) => '$record\n').join());
    if (!isZero('$label-status.txt')) {
      errors.add('$label: process did not pass');
    }
    final cases = <(Object?, Object?, Object?)>[];
    for (final raw in records) {
      try {
        final record = jsonDecode(raw);
        if (record is! Map ||
            !record.containsKey('backend') ||
            !record.containsKey('catalogSize') ||
            !record.containsKey('changedTools') ||
            !record.containsKey('revision') ||
            !record.containsKey('run') ||
            !record.containsKey('sampleCount') ||
            record['samples'] is! List) {
          throw const FormatException('missing or invalid fields');
        }
        cases.add((
          record['backend'],
          record['catalogSize'],
          record['changedTools'],
        ));
        if (record['revision'] != revision || record['run'] != label) {
          errors.add('$label: revision or run label mismatch');
        }
        if (record['sampleCount'] != 7 ||
            (record['samples'] as List).length != 7) {
          errors.add('$label: expected seven samples per case');
        }
      } on FormatException catch (error) {
        errors.add('$label: invalid record: $error');
      }
    }
    if (cases.length != 18 ||
        cases.toSet().length != 18 ||
        !cases.toSet().containsAll(expected)) {
      errors.add('$label: expected all 18 workload cases exactly once');
    }
  }
  return errors;
}
