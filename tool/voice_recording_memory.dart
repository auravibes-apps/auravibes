import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;

const _encoder = JsonEncoder.withIndent('  ');
const _service =
    'apps/auravibes_app/lib/features/chats/services/'
    'local_chat_attachment_service_io.dart';
const _probe =
    'apps/auravibes_app/test/performance/'
    'voice_recording_memory_test.dart';

void _write(String path, Object value) =>
    File(path).writeAsStringSync(_encoder.convert(value));

Future<String> _output(
  String executable,
  List<String> args, {
  String? cwd,
}) async {
  final result = await Process.run(executable, args, workingDirectory: cwd);
  if (result.exitCode != 0) {
    throw ProcessException(
      executable,
      args,
      '${result.stderr}',
      result.exitCode,
    );
  }
  return (result.stdout as String).trim();
}

Future<String> _hash(String path) async =>
    (await _output('shasum', ['-a', '256', path])).split(RegExp(r'\s+')).first;

Future<Map<String, Object?>> runCase(
  String checkout,
  String output,
  String label,
  int seconds,
  int repetition,
  bool irregular, {
  Duration? timeout,
  List<String>? commandOverride,
}) async {
  final name =
      '$label-${seconds}s-$repetition-${irregular ? 'irregular' : 'regular'}';
  final prefix = p.join(output, name);
  final command =
      commandOverride ??
      [
        'flutter',
        'test',
        'test/performance/voice_recording_memory_test.dart',
        '--no-pub',
        '--concurrency=1',
        '--reporter=expanded',
        '--enable-vmservice',
        '--dart-define=VOICE_MEMORY_PROBE=true',
        '--dart-define=VOICE_MEMORY_SECONDS=$seconds',
        '--dart-define=VOICE_MEMORY_IRREGULAR=$irregular',
      ];
  final record = <String, Object?>{
    'label': label,
    'seconds': seconds,
    'repetition': repetition,
    'irregular': irregular,
    'command': command,
    'status': 'started',
  };
  final started = Stopwatch()..start();
  _write('$prefix.run.json', record);
  stdout.writeln('Starting $name');
  final log = File('$prefix.log').openWrite();
  try {
    // A separate session lets timeout cleanup include Flutter worker children.
    const launch =
        r'POSIX::setsid() >= 0 or die "setsid: $!"; '
        r'exec @ARGV or die "exec: $!"';
    final process = await Process.start(
      'perl',
      ['-MPOSIX', '-e', launch, ...command],
      workingDirectory: p.join(checkout, 'apps/auravibes_app'),
      environment: {'VOICE_MEMORY_OUTPUT': prefix},
    );
    final stdoutDone = process.stdout.listen(log.add).asFuture<void>();
    final stderrDone = process.stderr.listen(log.add).asFuture<void>();
    try {
      final code = await process.exitCode.timeout(
        timeout ?? Duration(seconds: seconds + 150),
      );
      record['status'] = code == 0 ? 'passed' : 'failed';
      record['exit_code'] = code;
    } on TimeoutException {
      record['status'] = 'timed-out';
      Process.killPid(-process.pid);
      try {
        await process.exitCode.timeout(const Duration(seconds: 10));
      } on TimeoutException {
        // Escalation also handles a parent that exited before its children.
      }
      Process.killPid(-process.pid, ProcessSignal.sigkill);
      await process.exitCode;
    }
    await stderrDone;
    await stdoutDone;
    await log.close();
  } on Object catch (error) {
    record['status'] = 'failed';
    record['error'] = '$error';
    await log.close();
  }
  record['elapsed_seconds'] = started.elapsedMilliseconds / 1000;
  final result = File('$prefix.result.json');
  if (result.existsSync()) {
    try {
      record['result'] = jsonDecode(result.readAsStringSync());
    } on Object catch (error) {
      record['status'] = 'failed';
      record['error'] = 'Invalid result: $error';
    }
  } else if (record['status'] == 'passed') {
    record['status'] = 'missing-result';
  }
  _write('$prefix.run.json', record);
  stdout
    ..writeln('Finished $name: ${record['status']}')
    ..writeln('VOICE_MEMORY_RESULT ${jsonEncode(record)}');
  return record;
}

List<Map<String, Object?>> summarize(List<Map<String, Object?>> records) {
  final labels = records.map((r) => r['label']! as String).toSet().toList()
    ..sort();
  final rows = <Map<String, Object?>>[];
  for (final label in labels) {
    for (final seconds in [5, 30, 120]) {
      final cases = records
          .where(
            (r) =>
                r['label'] == label &&
                r['seconds'] == seconds &&
                r['irregular'] == false &&
                r['status'] == 'passed',
          )
          .map((r) => r['result']! as Map<String, dynamic>)
          .toList();
      if (cases.isEmpty) continue;
      final metrics = <String, Object?>{};
      void metric(String key, num Function(Map<String, dynamic>) value) {
        final values = cases.map(value).toList()..sort();
        final middle = values.length ~/ 2;
        metrics[key] = {
          'median': values.length.isOdd
              ? values[middle]
              : (values[middle - 1] + values[middle]) / 2,
          'min': values.first,
          'max': values.last,
        };
      }

      for (final key in [
        'process_max_rss_bytes',
        'sampled_peak_rss_bytes',
        'sampled_peak_heap_plus_external_bytes',
        'stop_microseconds',
      ]) {
        metric(key, (c) => c[key] as num);
      }
      metric(
        'idle_relative_peak_rss_bytes',
        (c) => math.max(
          0,
          (c['sampled_peak_rss_bytes'] as num) -
              (((c['phases'] as Map<String, dynamic>)['idle']
                      as Map<String, dynamic>)['rss_bytes']
                  as num),
        ),
      );
      metric(
        'finalization_increment_rss_bytes',
        (c) => math.max(
          0,
          (c['finalization_peak_rss_bytes'] as num) -
              (((c['phases'] as Map<String, dynamic>)['pre-stop']
                      as Map<String, dynamic>)['rss_bytes']
                  as num),
        ),
      );
      rows.add({
        'label': label,
        'seconds': seconds,
        'successful_repetitions': cases.length,
        'metrics': metrics,
      });
    }
  }
  return rows;
}

Future<void> verifySources(String output) async {
  final config = File('.dart_tool/package_config.json').absolute;
  final packages =
      (jsonDecode(config.readAsStringSync())
              as Map<String, dynamic>)['packages']
          as List<dynamic>;
  const darwinSource =
      'darwin/record_darwin/Sources/record_darwin/'
      'core/engine/AudioStreamProcessor.swift';
  const requests = {
    'record_platform_interface': [
      '2.2.0',
      'lib/src/types/record_config.dart',
      'this.sampleRate = 44100',
    ],
    'record_darwin': [
      '2.0.0',
      darwinSource,
      'sampleRate: Double(config.sampleRate)',
    ],
  };
  final sources = <String, Object?>{};
  for (final package in packages.cast<Map<String, dynamic>>()) {
    final name = package['name'] as String;
    final request = requests[name];
    if (request == null) continue;
    final root = config.parent.uri
        .resolve(package['rootUri'] as String)
        .toFilePath();
    final file = p.join(root, request[1]);
    final source = File(file).readAsStringSync();
    if (!source.contains(request[2]) ||
        !File(p.join(root, 'pubspec.yaml'))
            .readAsStringSync()
            .contains('version: ${request[0]}')) {
      throw StateError('Unexpected recorder source or version: $name');
    }
    sources[name] = {
      'version': request[0],
      'file': request[1],
      'sha256': await _hash(file),
      'sample_rate_lines': const LineSplitter()
          .convert(source)
          .where(
            (line) =>
                line.contains('sampleRate') || line.contains('pcmFormatInt16'),
          )
          .map((line) => line.trim())
          .toList(),
    };
  }
  if (sources.length != requests.length) {
    throw StateError('Missing recorder packages: $sources');
  }
  _write(p.join(output, 'recorder-sources.json'), sources);
}

Future<void> main(List<String> args) async {
  exitCode = await run(args);
}

Future<int> run(List<String> args) async {
  try {
    if (args.length == 2 && args.first == '--verify-sources') {
      await verifySources(args.last);
      return 0;
    }
    final options = <String, String>{};
    for (var i = 0; i < args.length; i += 2) {
      if (i + 1 >= args.length ||
          ![
            '--baseline',
            '--candidate',
            '--output',
            '--repetitions',
          ].contains(args[i])) {
        throw ArgumentError('Invalid arguments: $args');
      }
      options[args[i]] = args[i + 1];
    }
    for (final key in ['--baseline', '--candidate', '--output']) {
      if (!options.containsKey(key)) throw ArgumentError('$key is required');
    }
    final repetitions = int.parse(options['--repetitions'] ?? '3');
    if (repetitions < 1) throw ArgumentError('repetitions must be positive');
    final output = p.absolute(options['--output']!);
    Directory(output).createSync(recursive: true);
    final roots = {
      'baseline': p.absolute(options['--baseline']!),
      'candidate': p.absolute(options['--candidate']!),
    };
    final revisions = <String, Object?>{};
    for (final entry in roots.entries) {
      final root = entry.value;
      final sha = await _output('git', ['rev-parse', 'HEAD'], cwd: root);
      revisions[entry.key] = {
        'sha': sha,
        'service_sha256': await _hash(p.join(root, _service)),
        'service_revision': entry.key == 'baseline'
            ? Platform.environment['BASELINE_SHA'] ?? sha
            : sha,
        'probe_sha256': await _hash(p.join(root, _probe)),
        'lockfile_sha256': await _hash(p.join(root, 'pubspec.lock')),
        'fvm': jsonDecode(File(p.join(root, '.fvmrc')).readAsStringSync()),
      };
    }
    final limitations = [
      'Synthetic recorder; no microphone or native device allocation.',
      'Timer samples may miss synchronous allocation peaks.',
      'Process maximum RSS includes startup and warmup.',
      'Materiality requires review of the raw phase evidence.',
    ];
    if (Platform.environment.containsKey('BASELINE_SHA')) {
      limitations.add(
        'Baseline uses only the recorder service from its baseline revision; '
        'all other source and dependencies are from the candidate.',
      );
    }
    _write(p.join(output, 'metadata.json'), {
      'host': await _output('uname', ['-srv']),
      'machine': await _output('uname', ['-m']),
      'revisions': revisions,
      'limitations': limitations,
    });
    final records = <Map<String, Object?>>[];
    try {
      for (final seconds in [5, 30, 120]) {
        for (var repetition = 1; repetition <= repetitions; repetition++) {
          for (final entry in roots.entries) {
            records.add(
              await runCase(
                entry.value,
                output,
                entry.key,
                seconds,
                repetition,
                false,
              ),
            );
            _write(p.join(output, 'results.json'), records);
            if (records.last['status'] != 'passed') return 1;
          }
        }
        if (seconds == 120) {
          for (final entry in roots.entries) {
            records.add(
              await runCase(entry.value, output, entry.key, seconds, 1, true),
            );
            _write(p.join(output, 'results.json'), records);
            if (records.last['status'] != 'passed') return 1;
          }
        }
      }
    } finally {
      final summary = summarize(records);
      _write(p.join(output, 'summary.json'), summary);
      stdout.writeln('VOICE_MEMORY_SUMMARY ${jsonEncode(summary)}');
    }
    return records.isEmpty ? 1 : 0;
  } on Object catch (error) {
    stderr.writeln('Voice memory: $error');
    return 1;
  }
}
