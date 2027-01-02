import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'voice_recording_memory.dart' as probe;

void main() {
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('voice-memory-test-');
    Directory('${root.path}/apps/auravibes_app').createSync(recursive: true);
  });
  tearDown(() => root.deleteSync(recursive: true));

  test(
    'success without result is incomplete and failed runs retain evidence',
    () async {
      final prefix = '${root.path}/baseline-5s-1-regular';
      File('$prefix.samples.jsonl').writeAsStringSync('{"phase":"pre-stop"}\n');
      final missing = await probe.runCase(
        root.path,
        root.path,
        'baseline',
        5,
        1,
        false,
        commandOverride: ['sh', '-c', 'echo diagnostic'],
      );
      expect(missing['status'], 'missing-result');
      expect(File('$prefix.log').readAsStringSync(), contains('diagnostic'));
      final failed = await probe.runCase(
        root.path,
        root.path,
        'baseline',
        5,
        1,
        false,
        commandOverride: ['sh', '-c', 'exit 7'],
      );
      expect(failed['status'], 'failed');
      expect(failed['exit_code'], 7);
      expect(
        File('$prefix.samples.jsonl').readAsStringSync(),
        '{"phase":"pre-stop"}\n',
      );
    },
  );

  test('timeout records failure and terminates the worker and child', () async {
    final childFile = '${root.path}/child';
    final result = await probe.runCase(
      root.path,
      root.path,
      'baseline',
      5,
      1,
      false,
      timeout: const Duration(seconds: 1),
      commandOverride: [
        'sh',
        '-c',
        'sh -c \'trap "" TERM; exec sleep 60\' & echo \$! > "\$1"; wait',
        'worker',
        childFile,
      ],
    );
    expect(result['status'], 'timed-out');
    final saved = jsonDecode(
      File('${root.path}/baseline-5s-1-regular.run.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(saved['status'], 'timed-out');
    final child = int.parse(File(childFile).readAsStringSync().trim());
    final process = await Process.run('ps', ['-o', 'stat=', '-p', '$child']);
    expect(
      process.exitCode != 0 ||
          (process.stdout as String).trim().startsWith('Z'),
      isTrue,
      reason: 'child $child is still running: ${process.stdout}',
    );
  });

  test('summary matches fixed samples and uses finalization peak', () {
    Map<String, Object> sample(int peak, int finalPeak, int stop) => {
      'process_max_rss_bytes': 1000,
      'sampled_peak_rss_bytes': peak,
      'sampled_peak_heap_plus_external_bytes': 500,
      'finalization_peak_rss_bytes': finalPeak,
      'stop_microseconds': stop,
      'phases': {
        'idle': {'rss_bytes': 100},
        'pre-stop': {'rss_bytes': 600},
      },
    };
    final rows = probe.summarize([
      {
        'label': 'baseline',
        'seconds': 5,
        'irregular': false,
        'status': 'passed',
        'result': sample(900, 700, 50),
      },
      {
        'label': 'baseline',
        'seconds': 5,
        'irregular': false,
        'status': 'passed',
        'result': sample(1100, 500, 70),
      },
    ]);
    final metrics = rows.single['metrics']! as Map<String, Object?>;
    expect(metrics['idle_relative_peak_rss_bytes'], {
      'median': 900,
      'min': 800,
      'max': 1000,
    });
    expect(metrics['finalization_increment_rss_bytes'], {
      'median': 50,
      'min': 0,
      'max': 100,
    });
    expect(metrics['stop_microseconds'], {'median': 60, 'min': 50, 'max': 70});
  });

  test('missing required arguments produce a failure', () async {
    expect(await probe.run([]), 1);
  });

  test('matrix stops on failure and preserves partial evidence', () async {
    final bin = Directory('${root.path}/bin')..createSync();
    final flutter = File('${bin.path}/flutter')
      ..writeAsStringSync('#!/bin/sh\necho worker-failed\nexit 7\n');
    expect((await Process.run('chmod', ['+x', flutter.path])).exitCode, 0);
    final output = '${root.path}/evidence';
    final checkout = Directory.current.path;
    final result = await Process.run(
      Platform.resolvedExecutable,
      [
        'run',
        'tool/voice_recording_memory.dart',
        '--baseline',
        checkout,
        '--candidate',
        checkout,
        '--output',
        output,
      ],
      environment: {
        'PATH': '${bin.path}:${Platform.environment['PATH']}',
        'BASELINE_SHA': 'fixture-baseline',
      },
    );
    expect(result.exitCode, 1, reason: '${result.stderr}');
    final records = jsonDecode(
      File('$output/results.json').readAsStringSync(),
    ) as List<dynamic>;
    expect(records, hasLength(1));
    expect((records.single as Map)['status'], 'failed');
    expect(
      File('$output/baseline-5s-1-regular.log').readAsStringSync(),
      contains('worker-failed'),
    );
    expect(
      jsonDecode(File('$output/summary.json').readAsStringSync()),
      isEmpty,
    );
    final metadata = jsonDecode(
      File('$output/metadata.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final revisions = metadata['revisions'] as Map<String, dynamic>;
    final baseline = revisions['baseline'] as Map<String, dynamic>;
    final candidate = revisions['candidate'] as Map<String, dynamic>;
    expect(baseline['service_revision'], 'fixture-baseline');
    expect(baseline['lockfile_sha256'], candidate['lockfile_sha256']);
  });

  test('workflow requires validation and measurement to succeed', () async {
    final workflow = File('.github/workflows/voice-recording-memory.yml')
        .readAsStringSync();
    final collect = workflow.split('  collect:\n')[1].split('  measure:\n')[0];
    final measure = workflow.split('  measure:\n')[1];
    expect(collect, contains('dart run tool/voice_recording_memory.dart'));
    expect(collect, contains('Upload complete or partial evidence'));
    expect(measure, contains('needs: [probe, collect]'));
    expect(measure, contains('always()'));
    expect(
      'github.event.pull_request.head.repo.full_name == github.repository'
          .allMatches(workflow),
      hasLength(3),
    );
    final command = measure
        .split('\n')
        .firstWhere((line) => line.trim().startsWith('run: '))
        .trim()
        .substring(5);
    for (final first in ['success', 'failure', 'cancelled', 'skipped']) {
      for (final second in ['success', 'failure', 'cancelled', 'skipped']) {
        final result = await Process.run(
          'bash',
          ['-c', command],
          environment: {'PROBE_RESULT': first, 'COLLECT_RESULT': second},
        );
        expect(result.exitCode == 0, first == 'success' && second == 'success');
      }
    }
  });
}
