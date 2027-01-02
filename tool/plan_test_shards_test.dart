import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

const fakeTool = r'''
#!/usr/bin/env bash
set -eu
jq -cn '$ARGS.positional' --args -- "$(basename "$0")" "$@" >> "$PLAN_FIXTURE/calls.jsonl"
if [ "$(basename "$0")" = dart ]; then
  if jq -e '.planner_failure // false' "$PLAN_FIXTURE/state.json" >/dev/null; then exit 1; fi
  manifest=''
  count=0
  timings=''
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --manifest) manifest="$2"; shift ;;
      --shard-count) count="$2"; shift ;;
      --timings) timings="$2"; shift ;;
    esac
    shift
  done
  mode=fixed
  if [ -n "$timings" ]; then
    if jq -e '.planner_failure // false' "$timings" >/dev/null 2>&1; then exit 1; fi
    if jq -e '.usable // false' "$timings" >/dev/null 2>&1; then
      mode=timed
    else
      echo 'changed-test-selector: ignoring stale timing database' >&2
    fi
  fi
  jq -c --argjson count "$count" --arg mode "$mode" '
    (if .mode == "full" then {"packages/auravibes_engine": [], "apps/auravibes_app": []} else .packages end)
    | {include: [keys[] | if . == "apps/auravibes_app" then
        . as $package | range(0; $count) | {package: $package, shardMode: $mode, shardIndex: .}
      else {package: ., shardMode: "fixed"} end]}
  ' "$manifest"
elif [[ "$2" == *'/actions/artifacts?'* ]]; then
  if jq -e '.listing_failure // false' "$PLAN_FIXTURE/state.json" >/dev/null; then exit 1; fi
  jq -r "$4" "$PLAN_FIXTURE/artifacts.json"
else
  artifact_id="${2##*/artifacts/}"
  artifact_id="${artifact_id%%/*}"
  if jq -e --argjson id "$artifact_id" '.runs[] | select(.id == $id) | .download_failure // false' "$PLAN_FIXTURE/state.json" >/dev/null; then exit 1; fi
  cat "$PLAN_FIXTURE/$artifact_id.zip"
fi
''';

void main() {
  final root = Directory.current.absolute.path;
  late Directory fixture;

  setUp(() => fixture = Directory.systemTemp.createTempSync('shard-plan-'));
  tearDown(() => fixture.deleteSync(recursive: true));

  Future<({ProcessResult result, Directory plan, List<List<dynamic>> calls})>
  runPlan(
    List<Map<String, dynamic>> runs, {
    bool app = true,
    bool full = false,
    bool clockBackward = false,
    bool listingFailure = false,
    bool plannerFailure = false,
  }) async {
    final bin = Directory('${fixture.path}/bin')..createSync();
    for (final name in ['dart', 'gh']) {
      File('${bin.path}/$name').writeAsStringSync(fakeTool);
    }
    if (clockBackward) {
      File('${bin.path}/ruby').writeAsStringSync(r'''
#!/bin/sh
if [ -e "$PLAN_FIXTURE/clock-called" ]; then echo 1000; else touch "$PLAN_FIXTURE/clock-called"; echo 2000; fi
''');
    }
    final chmod = await Process.run('chmod', ['-R', '+x', bin.path]);
    expect(chmod.exitCode, 0, reason: '${chmod.stderr}');
    File('${fixture.path}/state.json').writeAsStringSync(
      jsonEncode({
        'runs': runs,
        'listing_failure': listingFailure,
        'planner_failure': plannerFailure,
      }),
    );
    final artifacts = <Map<String, dynamic>>[];
    for (var index = 0; index < runs.length; index++) {
      final run = runs[index];
      final id = run['id'];
      if (run['missing'] != true) {
        artifacts.add({
          'id': id,
          'expired': run['expired'] ?? false,
          'created_at':
              run['created_at'] ??
              '2026-01-01T00:00:'
                  '${(runs.length - index).toString().padLeft(2, '0')}Z',
          'workflow_run': {'id': id, 'head_branch': run['branch'] ?? 'main'},
        });
      }
      final archive = File('${fixture.path}/$id.zip');
      if (run['corrupt_zip'] == true) {
        archive.writeAsStringSync('not a zip');
      } else {
        final name = run['filename'] as String? ?? 'test_timings.json';
        final input = File('${fixture.path}/$name')
          ..writeAsStringSync(run['contents'] as String? ?? '{"usable": true}');
        final zip = await Process.run('zip', [
          '-q',
          archive.path,
          name,
        ], workingDirectory: fixture.path);
        expect(zip.exitCode, 0, reason: '${zip.stderr}');
        input.deleteSync();
      }
    }
    File('${fixture.path}/artifacts.json')
        .writeAsStringSync(jsonEncode({'artifacts': artifacts}));
    final manifest = File('${fixture.path}/manifest.json')
      ..writeAsStringSync(
        jsonEncode(
          full
              ? {'mode': 'full', 'reason': 'fixture'}
              : {
                  'mode': 'affected',
                  'reason': 'fixture',
                  'packages': {
                    'packages/auravibes_engine': ['test/engine_test.dart'],
                    if (app) 'apps/auravibes_app': ['test/app_test.dart'],
                  },
                },
        ),
      );
    final plan = Directory('${fixture.path}/plan');
    final result = await Process.run(
      'bash',
      ['$root/tool/plan_test_shards.sh', manifest.path, plan.path],
      workingDirectory: root,
      environment: {
        'PATH': '${bin.path}:${Platform.environment['PATH']}',
        'GITHUB_REPOSITORY': 'auravibes-apps/auravibes',
        'PLAN_FIXTURE': fixture.path,
      },
    );
    final callsFile = File('${fixture.path}/calls.jsonl');
    final calls = callsFile.existsSync()
        ? callsFile
              .readAsLinesSync()
              .map((line) => jsonDecode(line) as List<dynamic>)
              .toList()
        : <List<dynamic>>[];
    return (result: result, plan: plan, calls: calls);
  }

  String read(Directory plan, String name) =>
      File('${plan.path}/$name').readAsStringSync();
  List<Map<String, dynamic>> rows(Directory plan) =>
      ((jsonDecode(read(plan, 'matrix.json'))
                  as Map<String, dynamic>)['include']
              as List)
          .cast<Map<String, dynamic>>();

  test('clamps a backwards clock to zero', () async {
    final run = await runPlan([
      {'id': 1},
    ], clockBackward: true);
    expect(run.result.exitCode, 0, reason: '${run.result.stderr}');
    expect(read(run.plan, 'timing-lookup.txt'), contains('duration_ms=0 '));
  });

  test('tries older artifact when newest is rejected', () async {
    final run = await runPlan([
      {'id': 2, 'contents': '{"usable": false}'},
      {'id': 1},
    ]);
    expect(run.result.exitCode, 0, reason: '${run.result.stderr}');
    expect(read(run.plan, 'timing-source.txt').trim(), 'main run 1');
    final log = read(run.plan, 'timing-lookup.txt');
    expect(log, contains('planner rejected timings'));
    expect(log, contains('ignoring stale timing database'));
    final matrix = rows(run.plan);
    expect(matrix, hasLength(5));
    expect(matrix.where((row) => row['shardMode'] == 'timed'), hasLength(4));
    expect(
      matrix
          .where((row) => row['shardMode'] == 'timed')
          .map((row) => row['shardIndex']),
      [0, 1, 2, 3],
    );
    expect(
      matrix.where((row) => row['package'] == 'packages/auravibes_engine'),
      hasLength(1),
    );
    final listing = run.calls.firstWhere(
      (call) => call[0] == 'gh' && '${call[2]}'.contains('/actions/artifacts?'),
    );
    expect(listing[2], contains('name=test-timings'));
    expect(listing[2], contains('per_page=100'));
    expect(
      log,
      matches(
        RegExp(
          r'duration_ms=\d+ main_runs_examined=2 artifact_list_requests=1 artifact_download_requests=2',
        ),
      ),
    );
  });

  test('accepts newest main artifact and skips older downloads', () async {
    final run = await runPlan([
      {'id': 1, 'created_at': '2026-01-01T00:00:01Z'},
      {'id': 2, 'created_at': '2026-01-01T00:00:02Z'},
      {
        'id': 3,
        'branch': 'feature/other',
        'created_at': '2026-01-01T00:00:03Z',
      },
    ]);
    expect(run.result.exitCode, 0, reason: '${run.result.stderr}');
    expect(read(run.plan, 'timing-source.txt').trim(), 'main run 2');
    final downloads = run.calls.where(
      (call) => call[0] == 'gh' && '${call[2]}'.endsWith('/zip'),
    );
    expect(downloads.map((call) => call[2]), [
      'repos/auravibes-apps/auravibes/actions/artifacts/2/zip',
    ]);
    expect(run.calls.where((call) => call[0] == 'dart'), hasLength(1));
    expect(
      read(run.plan, 'timing-lookup.txt'),
      matches(
        RegExp(
          r'duration_ms=\d+ main_runs_examined=1 artifact_list_requests=1 artifact_download_requests=1',
        ),
      ),
    );
  });

  test('full selection uses twelve timed shards', () async {
    final run = await runPlan([
      {'id': 1},
    ], full: true);
    expect(run.result.exitCode, 0, reason: '${run.result.stderr}');
    expect(
      rows(run.plan).where((row) => row['shardMode'] == 'timed'),
      hasLength(12),
    );
    expect(read(run.plan, 'timing-source.txt').trim(), 'main run 1');
    expect(run.calls.where((call) => call[0] == 'dart'), hasLength(1));
  });

  for (final (failure, message) in <(Map<String, dynamic>, String)>[
    ({'download_failure': true}, 'download failed'),
    ({'corrupt_zip': true}, 'missing or unreadable'),
    ({'filename': 'wrong.json'}, 'missing or unreadable'),
    ({'contents': ''}, 'missing or unreadable'),
    ({'contents': 'invalid json'}, 'planner rejected timings'),
    ({'contents': '{"planner_failure": true}'}, 'shard planner failed'),
  ]) {
    test('continues to older artifact after $failure', () async {
      final run = await runPlan([
        {'id': 2, ...failure},
        {'id': 1},
      ]);
      expect(run.result.exitCode, 0, reason: '${run.result.stderr}');
      expect(read(run.plan, 'timing-source.txt').trim(), 'main run 1');
      expect(read(run.plan, 'timing-lookup.txt'), contains(message));
    });
  }

  for (final (runs, listingFailure) in <(List<Map<String, dynamic>>, bool)>[
    ([], true),
    (
      [
        {'id': 1, 'missing': true},
      ],
      false,
    ),
    (
      [
        {'id': 1, 'expired': true},
      ],
      false,
    ),
  ]) {
    test(
      'lookup outage keeps full fixed matrix: $runs $listingFailure',
      () async {
        final run = await runPlan(
          runs,
          full: true,
          listingFailure: listingFailure,
        );
        expect(run.result.exitCode, 0, reason: '${run.result.stderr}');
        expect(
          read(run.plan, 'timing-source.txt').trim(),
          'fixed shard fallback',
        );
        expect(rows(run.plan), hasLength(13));
        expect(
          rows(run.plan).every((row) => row['shardMode'] == 'fixed'),
          isTrue,
        );
        final log = read(run.plan, 'timing-lookup.txt');
        expect(log, contains('::warning::'));
        expect(
          log,
          matches(
            RegExp(
              r'duration_ms=\d+ main_runs_examined=0 artifact_list_requests=1 artifact_download_requests=0',
            ),
          ),
        );
        expect(run.calls.where((call) => call[0] == 'dart'), hasLength(1));
      },
    );
  }

  test('skips network when no app tests are selected', () async {
    final run = await runPlan([], app: false);
    expect(run.result.exitCode, 0, reason: '${run.result.stderr}');
    expect(read(run.plan, 'timing-source.txt'), contains('not needed'));
    expect(run.calls.where((call) => call[0] == 'gh'), isEmpty);
    expect(
      read(run.plan, 'timing-lookup.txt'),
      contains(
        'duration_ms=0 main_runs_examined=0 artifact_list_requests=0 '
        'artifact_download_requests=0',
      ),
    );
  });

  test('planner failure does not publish matrix', () async {
    final run = await runPlan([], plannerFailure: true);
    expect(run.result.exitCode, isNot(0));
    expect(File('${run.plan.path}/matrix.json').existsSync(), isFalse);
  });
}
