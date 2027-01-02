import 'dart:convert';
import 'dart:io';

import 'agent_worktree.dart' as worktree;

void expect(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final parsed = worktree.parseWorktrees(
    'worktree /repo\nbranch refs/heads/main\n\nworktree /old\ndetached\nprunable missing\n',
  );
  expect(
    parsed.length == 2 &&
        parsed.first['branch'] == 'main' &&
        parsed.last['prunable'] == 'missing',
    'worktree parsing',
  );
  expect(
    worktree.mentionsIssue('fix #12', 12) &&
        !worktree.mentionsIssue('issue-123', 12),
    'issue boundaries',
  );
  final report = worktree.formatDoctor([
    {
      'name': 'cache',
      'status': 'warning',
      'expected': 'expected',
      'observed': 'observed',
      'next_step': '1. one\n2. two',
    },
    {
      'name': 'sdk',
      'status': 'unknown',
      'expected': 'expected',
      'observed': 'observed',
      'next_step': 'inspect',
    },
  ]);
  expect(
    report.contains('UNVERIFIED WARNING') &&
        report.contains('UNKNOWN') &&
        report.contains('  Next steps:\n    1. one\n    2. two'),
    'doctor text output',
  );

  final temp = Directory.systemTemp.createTempSync('agent worktree test ');
  try {
    final root = Directory('${temp.path}/checkout')..createSync();
    final alias = Link('${temp.path}/alias')..createSync(root.path);
    expect(
      worktree.resolved('${alias.path}/missing') ==
          '${root.resolveSymbolicLinksSync()}/missing',
      'missing paths must resolve parent symlinks',
    );
    File('${root.path}/.fvmrc').writeAsStringSync('{"flutter":"3.47.9"}');
    File('${root.path}/pubspec.yaml').writeAsStringSync(
      'melos:\n  sdkPath: .fvm/flutter_sdk\n  command:\n    bootstrap:\n',
    );
    final missing = worktree.readiness(root.path);
    expect(
      missing[0]['ok'] == false && missing[1]['ok'] == false,
      'missing SDK and package config must block',
    );
    expect(
      worktree
              .doctor(root.path)
              .firstWhere((c) => c['name'] == 'pinned Flutter SDK')['status'] ==
          'mismatch',
      'doctor must report missing SDK',
    );
    File('${root.path}/.fvmrc').writeAsStringSync('{');
    expect(
      worktree
              .doctor(root.path)
              .firstWhere((c) => c['name'] == 'pinned Flutter SDK')['status'] ==
          'unknown',
      'doctor must report invalid pin',
    );
    File('${root.path}/.fvmrc').writeAsStringSync('{"flutter":"3.47.9"}');
    final sdk = Directory('${temp.path}/3.47.9')..createSync();
    Directory('${root.path}/.fvm').createSync();
    Link('${root.path}/.fvm/flutter_sdk').createSync(sdk.path);
    final app = Directory('${root.path}/apps/auravibes_app')
      ..createSync(recursive: true);
    File('${app.path}/devtools_options.yaml')
        .writeAsStringSync('extensions: []');
    Directory('${root.path}/.dart_tool').createSync();
    final config = File('${root.path}/.dart_tool/package_config.json')
      ..writeAsStringSync(
        jsonEncode({
          'packages': [
            {'name': 'auravibes_app', 'rootUri': '../apps/auravibes_app'},
          ],
        }),
      );
    expect(
      worktree.readiness(root.path).every((c) => c['ok'] == true),
      'valid setup must be ready',
    );
    final metadata = File('${sdk.path}/bin/cache/flutter.version.json');
    metadata.parent.createSync(recursive: true);
    metadata.writeAsStringSync('{"frameworkVersion":"3.47.8"}');
    Map<String, String> diagnostic(
      String name, {
      String? pubCache,
      bool? Function(String)? canWrite,
    }) => worktree
        .doctor(root.path, pubCache: pubCache, canWrite: canWrite)
        .firstWhere((c) => c['name'] == name);
    expect(
      diagnostic('pinned Flutter SDK')['observed'] ==
          'flutter.version.json reports Flutter 3.47.8',
      'SDK version mismatch',
    );
    metadata.writeAsStringSync('{"frameworkVersion":"3.47.9"}');
    expect(
      diagnostic('pinned Flutter SDK')['status'] == 'pass',
      'matching SDK metadata',
    );
    metadata.deleteSync();
    expect(
      diagnostic('pinned Flutter SDK')['status'] == 'unknown',
      'missing SDK metadata is unknown',
    );
    expect(
      diagnostic('pinned Flutter SDK')['next_step'] ==
          'cat ${worktree.shellQuote(worktree.resolved(metadata.path))}',
      'SDK metadata inspection must quote paths with spaces',
    );
    Link('${root.path}/.fvm/flutter_sdk').deleteSync();
    Link('${root.path}/.fvm/flutter_sdk')
        .createSync('${temp.path}/missing-sdk');
    expect(
      diagnostic('pinned Flutter SDK')['observed'] ==
          'dangling .fvm/flutter_sdk link',
      'dangling SDK',
    );
    Link('${root.path}/.fvm/flutter_sdk').deleteSync();
    Link('${root.path}/.fvm/flutter_sdk').createSync(sdk.path);
    File('${root.path}/pubspec.yaml')
        .writeAsStringSync('melos:\n  sdkPath: .fvm/flutter_sdk\n');
    expect(
      diagnostic('Melos bootstrap configuration')['status'] == 'mismatch',
      'missing Melos bootstrap',
    );
    File('${root.path}/pubspec.yaml').writeAsStringSync(
      'melos:\n  sdkPath: .fvm/flutter_sdk\n  command:\n    bootstrap:\n',
    );
    final cache = Directory('${temp.path}/shared cache')..createSync();
    final cacheBefore = cache.listSync().length;
    if (!Platform.isWindows) {
      expect(worktree.writable(cache.path) == true, 'native access check');
    }
    expect(
      diagnostic(
            'Pub cache',
            pubCache: cache.path,
            canWrite: (_) => false,
          )['status'] ==
          'mismatch',
      'unwritable cache',
    );
    expect(
      diagnostic(
            'Pub cache',
            pubCache: cache.path,
            canWrite: (_) => true,
          )['status'] ==
          'warning',
      'shared cache warning',
    );
    expect(
      diagnostic('Pub cache', pubCache: '${temp.path}/missing')['status'] ==
          'unknown',
      'missing cache unknown',
    );
    expect(
      cache.listSync().length == cacheBefore,
      'doctor must not modify cache',
    );
    expect(
      worktree.shellQuote("a'b") == "'a'\"'\"'b'",
      'shell-safe diagnostic paths',
    );
    config.writeAsStringSync(
      jsonEncode({
        'packages': [
          {'name': 'auravibes_app', 'rootUri': '../../outside'},
        ],
      }),
    );
    expect(
      worktree.readiness(root.path)[1]['ok'] == false,
      'stale package config must block',
    );
    expect(
      diagnostic(
        'resolved Pub workspace config',
      )['observed']!.contains('outside this worktree'),
      'doctor reports stale package scope',
    );
    config.writeAsStringSync(
      jsonEncode({
        'packages': [
          {'name': 'auravibes_app', 'rootUri': 'https://example.test/app'},
        ],
      }),
    );
    expect(
      diagnostic('resolved Pub workspace config')['status'] == 'unknown',
      'unsupported package URI is unknown',
    );
    config.writeAsStringSync('{');
    expect(
      diagnostic(
        'resolved Pub workspace config',
      )['observed']!.contains('invalid package configuration JSON'),
      'malformed package config',
    );
    config.writeAsStringSync(
      jsonEncode({
        'packages': [
          {'name': 'auravibes_app', 'rootUri': '../../outside'},
        ],
      }),
    );

    final git = Process.runSync('git', ['init', '-q', root.path]);
    expect(git.exitCode == 0, 'git init failed: ${git.stderr}');
    final commit = Process.runSync('git', [
      '-c',
      'user.name=Test',
      '-c',
      'user.email=test@example.test',
      'commit',
      '--allow-empty',
      '-qm',
      'fixture',
    ], workingDirectory: root.path);
    expect(commit.exitCode == 0, 'git commit failed: ${commit.stderr}');
    final branch = Process.runSync('git', [
      'branch',
      'issue-12-test',
    ], workingDirectory: root.path);
    expect(branch.exitCode == 0, 'git branch failed: ${branch.stderr}');
    final linked = Process.runSync('git', [
      'worktree',
      'add',
      '-qb',
      'issue-12-other',
      '${temp.path}/other',
    ], workingDirectory: root.path);
    expect(linked.exitCode == 0, 'git worktree add failed: ${linked.stderr}');
    final script = File('tool/agent_worktree.dart').absolute.path;
    final packageConfig = File('tool/standalone_package_config.json')
        .absolute
        .path;
    if (!Platform.isWindows) {
      final doctor = Process.runSync(
        Platform.resolvedExecutable,
        ['--packages=$packageConfig', script, 'doctor', '--json'],
        workingDirectory: root.path,
        environment: {'PATH': '/usr/bin:/bin'},
      );
      final checks = jsonDecode(doctor.stdout as String) as List;
      final fvm = checks.cast<Map<String, dynamic>>().firstWhere(
        (c) => c['name'] == 'FVM CLI',
      );
      expect(
        doctor.exitCode == 1 && fvm['status'] == 'mismatch',
        'doctor reports missing FVM CLI',
      );
    }
    final result = Process.runSync(Platform.resolvedExecutable, [
      '--packages=$packageConfig',
      script,
      'preflight',
      '--json',
    ], workingDirectory: root.path);
    expect(
      result.exitCode == 1,
      'stale config preflight must fail: ${result.stderr}',
    );
    final decoded = jsonDecode(result.stdout as String) as Map;
    expect(
      ((decoded['checks'] as List)[1] as Map)['ok'] == false,
      'preflight reports stale config',
    );
    Link('${root.path}/.fvm/flutter_sdk').deleteSync();
    config.deleteSync();
    final bin = Directory('${temp.path}/bin')..createSync();
    final gh = File('${bin.path}/gh')
      ..writeAsStringSync(r'''
#!/bin/sh
if [ "$1 $2" = "issue view" ]; then
  printf '%s\n' '{"number":12,"title":"Example","state":"OPEN"}'
else
  printf '%s\n' '[{"number":99,"title":"Fix","body":"Closes #12","headRefName":"fix-99","url":"https://example.test/99"}]'
fi
''');
    expect(
      Process.runSync('chmod', ['+x', gh.path]).exitCode == 0,
      'chmod failed',
    );
    final conflict = Process.runSync(
      Platform.resolvedExecutable,
      [
        '--packages=$packageConfig',
        script,
        'preflight',
        '--issue',
        '12',
        '--json',
      ],
      workingDirectory: root.path,
      environment: {'PATH': '${bin.path}:${Platform.environment['PATH']}'},
    );
    expect(
      conflict.exitCode == 1,
      'preflight should block: ${conflict.stderr}',
    );
    final preflight = jsonDecode(conflict.stdout as String) as Map;
    expect(
      (preflight['checks'] as List)
          .take(2)
          .every((c) => (c as Map)['ok'] == false),
      'missing setup must be reported',
    );
    expect(
      ((preflight['conflicts'] as Map)['pull_requests'] as List).length == 1,
      'issue conflict must be reported without setup',
    );
    expect(
      ((preflight['conflicts'] as Map)['branches'] as List).contains(
        'issue-12-test',
      ),
      'branch conflict must be reported',
    );
    expect(
      ((preflight['conflicts'] as Map)['worktrees'] as List).length == 1,
      'linked worktree conflict must be reported',
    );
    final status = Process.runSync(Platform.resolvedExecutable, [
      '--packages=$packageConfig',
      script,
      'status',
      '--json',
    ], workingDirectory: root.path);
    expect(
      status.exitCode == 0 &&
          ((jsonDecode(status.stdout as String) as Map)['worktrees'] as List)
              .isNotEmpty,
      'status must work without setup: ${status.stderr}',
    );
    final fvm = File('${bin.path}/fvm')
      ..writeAsStringSync('#!/bin/sh\nexit 0\n');
    expect(
      Process.runSync('chmod', ['+x', fvm.path]).exitCode == 0,
      'chmod fvm failed',
    );
    Link('${root.path}/.fvm/flutter_sdk').createSync(sdk.path);
    config.writeAsStringSync(
      jsonEncode({
        'packages': [
          {'name': 'auravibes_app', 'rootUri': '../apps/auravibes_app'},
        ],
      }),
    );
    final unknown = Process.runSync(
      Platform.resolvedExecutable,
      ['--packages=$packageConfig', script, 'doctor', '--json'],
      workingDirectory: root.path,
      environment: {
        'PATH': '${bin.path}:${Platform.environment['PATH']}',
        'PUB_CACHE': cache.path,
      },
    );
    final unknownChecks = (jsonDecode(unknown.stdout as String) as List)
        .cast<Map<String, dynamic>>();
    expect(
      unknown.exitCode == 0 &&
          unknownChecks.any((c) => c['status'] == 'unknown') &&
          unknownChecks.any((c) => c['status'] == 'warning'),
      'unknown and warning must be nonfatal: ${unknown.stderr}',
    );
    final fakeGit = File('${bin.path}/git')
      ..writeAsStringSync(r'''
#!/bin/sh
case "$*" in
  'rev-parse --show-toplevel') printf '%s\n' "$FIXTURE_ROOT" ;;
  'worktree list --porcelain') printf 'worktree %s\nbranch refs/heads/main\n\n' "$FIXTURE_ROOT" ;;
  'status --porcelain --untracked-files=normal') echo 'status failed' >&2; exit 1 ;;
  *) exit 2 ;;
esac
''');
    expect(
      Process.runSync('chmod', ['+x', fakeGit.path]).exitCode == 0,
      'chmod git failed',
    );
    final failedStatus = Process.runSync(
      Platform.resolvedExecutable,
      ['--packages=$packageConfig', script, 'status', '--json'],
      workingDirectory: root.path,
      environment: {
        'PATH': '${bin.path}:${Platform.environment['PATH']}',
        'FIXTURE_ROOT': root.path,
      },
    );
    final worktrees =
        (jsonDecode(failedStatus.stdout as String) as Map)['worktrees'] as List;
    expect(
      (worktrees.single as Map)['state'] == 'error' &&
          (worktrees.single as Map)['ready'] == false,
      'git status failure must block readiness',
    );
  } finally {
    temp.deleteSync(recursive: true);
  }
  stdout.writeln('agent_worktree tests passed');
}
