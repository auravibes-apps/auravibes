import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'ci_summary.dart' as summary;

void main() {
  test('plan explains modes, bounded paths, metrics and escaping', () {
    final paths = [
      'test/<script>`evil</script>_test.dart',
      for (var i = 0; i < 60; i++) 'test/${i}_test.dart',
    ];
    final output = summary.planSummary(
      {
        'mode': 'affected',
        'reason': '<unsafe>',
        'packages': {'app': paths},
      },
      {
        'include': [
          {
            'package': 'app',
            'shardMode': 'native',
            'shardIndex': 0,
            'totalShards': 3,
          },
        ],
      },
      'fixed shard fallback',
      'https://example.test/plan?a=1&b=2',
      'Lookup metrics: duration_ms=1840 main_runs_examined=2 '
          'artifact_list_requests=1 artifact_download_requests=1\n',
    );
    expect(
      output,
      contains(
        'Historical timing lookup: 1.8 s; 2 main runs examined; '
        '2 artifact requests (1 listing request, 1 download).',
      ),
    );
    expect(output, contains('&lt;script&gt;'));
    expect(output, isNot(contains('<script>')));
    expect(output, contains('21 more paths'));
    expect(output, isNot(contains('test/59')));
    expect(output, contains('https://example.test/plan?a=1&amp;b=2'));
    for (final (mode, reason, expected) in [
      ('full', 'non-PR run', 'Intentional full run'),
      ('full', 'selector failed', 'Selector fallback'),
      ('none', 'No executable test input.', 'No tests were scheduled'),
    ]) {
      expect(
        summary.planSummary(
          {'mode': mode, 'reason': reason},
          {'include': <Object?>[]},
          'fixed',
          '',
        ),
        contains(expected),
      );
    }
    expect(
      summary.timingLookupSummary('Lookup metrics: duration_ms=bad'),
      isNull,
    );
  });

  test('failed native and timed shards retain quoted replay commands', () {
    final command = {
      'package': 'apps/app',
      'tool': 'flutter',
      'arguments': [
        'test',
        'test/a test.dart',
        "test/quote's_test.dart",
        '--file-reporter=json:/runner/report.json',
      ],
    };
    expect(
      summary.replayCommand(command),
      "(cd apps/app && fvm flutter test 'test/a test.dart' 'test/quote'\"'\"'s_test.dart')",
    );
    for (final mode in ['fixed', 'timed']) {
      final output = summary.shardSummary(
        {
          'mode': 'affected',
          'reason': 'reverse import impact',
          'packages': {
            'apps/app': ['test/a_test.dart'],
          },
        },
        {
          'package': 'apps/app',
          'shardMode': mode,
          'shardIndex': 1,
          'totalShards': 3,
          'paths': ['test/a_test.dart'],
        },
        'main run 123',
        [command],
        true,
        'https://example.test/report',
      );
      expect(output, contains('Failed shard replay'));
      expect(
        output,
        contains(summary.htmlEscape(summary.replayCommand(command))),
      );
      expect(output, contains('main run 123'));
      expect(output, contains('https://example.test/report'));
    }
  });

  test('CLI handles complete, missing and malformed reports', () {
    final dir = Directory.systemTemp.createTempSync('ci_summary_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final plan = Directory('${dir.path}/plan')..createSync();
    final report = Directory('${dir.path}/report')..createSync();
    final output = File('${dir.path}/summary');
    final row = {
      'package': 'app',
      'shardMode': 'timed',
      'shardIndex': 0,
      'totalShards': 1,
      'paths': ['test/a.dart'],
    };
    File('${plan.path}/changed-tests.json').writeAsStringSync(
      jsonEncode({
        'mode': 'affected',
        'reason': 'changed',
        'packages': {
          'app': ['test/a.dart'],
        },
      }),
    );
    File('${plan.path}/matrix.json').writeAsStringSync(
      jsonEncode({
        'include': [row],
      }),
    );
    File('${plan.path}/timing-source.txt').writeAsStringSync('fixed\n');
    File('${plan.path}/timing-lookup.txt').writeAsStringSync('');
    final command = {
      'package': 'app',
      'tool': 'dart',
      'arguments': ['test', 'test/a.dart'],
    };
    final commandFile = File('${report.path}/command-a.json')
      ..writeAsStringSync(jsonEncode(command));
    ProcessResult run(List<String> args) => Process.runSync(
      Platform.resolvedExecutable,
      ['tool/ci_summary.dart', ...args],
      environment: {
        'GITHUB_STEP_SUMMARY': output.path,
        'MATRIX_ROW': jsonEncode(row),
        'TEST_OUTCOME': 'failure',
      },
    );
    expect(run(['plan', '--plan-dir', plan.path]).exitCode, 0);
    expect(output.readAsStringSync(), contains('## Test plan'));
    expect(run(['replay', '--report-dir', report.path]).exitCode, 0);
    expect(
      File('${report.path}/local-replay.txt').readAsStringSync(),
      '${summary.replayCommand(command)}\n',
    );
    expect(
      run(['shard', '--plan-dir', plan.path, '--report-dir', report.path])
          .exitCode,
      0,
    );
    expect(output.readAsStringSync(), contains('## Test shard'));
    commandFile.deleteSync();
    expect(run(['replay', '--report-dir', report.path]).exitCode, 0);
    expect(File('${report.path}/local-replay.txt').readAsStringSync(), '\n');
    commandFile.writeAsStringSync('{broken');
    expect(run(['replay', '--report-dir', report.path]).exitCode, isNot(0));
    File('${plan.path}/matrix.json').writeAsStringSync(
      jsonEncode({
        'include': [<String, Object?>{}],
      }),
    );
    expect(run(['plan', '--plan-dir', plan.path]).exitCode, isNot(0));
    File('${plan.path}/matrix.json').deleteSync();
    expect(run(['plan', '--plan-dir', plan.path]).exitCode, isNot(0));
  });
}
