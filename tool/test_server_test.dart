import 'dart:io';

import 'package:test/test.dart';

void main() {
  final sourceRoot = Directory.current.absolute.path;
  late Directory temporary;
  late String root;
  late File log;
  late Map<String, String> environment;

  setUp(() async {
    temporary = Directory.systemTemp.createTempSync('server-entrypoint-');
    root = '${temporary.resolveSymbolicLinksSync()}/worktree with spaces';
    for (final path in ['scripts', 'tool', 'apps/auravibes_server', 'bin']) {
      Directory('$root/$path').createSync(recursive: true);
    }
    for (final name in ['test_server.sh', 'serverpod_worktree_env.sh']) {
      File('$sourceRoot/scripts/$name').copySync('$root/scripts/$name');
    }
    final git = await Process.run('git', ['init', '-q', root]);
    expect(git.exitCode, 0, reason: '${git.stderr}');
    log = File('$root/calls');
    environment = Map.of(Platform.environment)
      ..removeWhere(
        (key, _) => [
          'DOCKER_EXIT',
          'DATABASE_EXIT',
          'PORT_OVERRIDE',
          'CREDENTIAL_EXIT',
          'TEST_EXIT',
        ].contains(key),
      )
      ..['PATH'] = '$root/bin:${Platform.environment['PATH']}'
      ..['CALL_LOG'] = log.path;

    final docker = File('$root/bin/docker')
      ..writeAsStringSync(r'''
#!/usr/bin/env bash
echo docker-private-detail >&2
if [[ "$1" == info ]]; then exit "${DOCKER_EXIT:-0}"; fi
[[ "$1" == compose && "$2" == --project-name && "$3" == "$AURAVIBES_SERVER_PROJECT" ]] || exit 9
[[ " $* " == *' postgres_test '* ]] || exit 9
if [[ " $* " == *' pg_isready '* ]]; then exit "${DATABASE_EXIT:-0}"; fi
if [[ " $* " == *' port '* ]]; then
  echo "${PORT_OVERRIDE:-127.0.0.1:$AURAVIBES_SERVER_TEST_POSTGRES_PORT}"
  exit 0
fi
exit 9
''');
    final fvm = File('$root/bin/fvm')
      ..writeAsStringSync(r'''
#!/usr/bin/env bash
printf '%s\0' "$PWD" "$SERVERPOD_DATABASE_PORT" "$AURAVIBES_SERVER_TEST_POSTGRES_PORT" "$SERVERPOD_DATABASE_HOST" "$#" "$@" >> "$CALL_LOG"
if [[ " $* " == *' check_test_credentials.dart '* || " $* " == *'/check_test_credentials.dart '* ]]; then
  exit "${CREDENTIAL_EXIT:-0}"
fi
exit "${TEST_EXIT:-0}"
''');
    final chmod = await Process.run('chmod', ['+x', docker.path, fvm.path]);
    expect(chmod.exitCode, 0, reason: '${chmod.stderr}');
  });

  tearDown(() {
    temporary.deleteSync(recursive: true);
    expect(temporary.existsSync(), isFalse);
  });

  Future<ProcessResult> runScript([List<String> args = const [], String? cwd]) {
    return Process.run(
      'bash',
      ['$root/scripts/test_server.sh', ...args],
      workingDirectory: cwd ?? root,
      environment: environment,
      includeParentEnvironment: false,
    );
  }

  List<
    ({String cwd, String port, String expected, String host, List<String> args})
  >
  calls() {
    final fields = log.readAsStringSync().split('\x00');
    final result =
        <
          ({
            String cwd,
            String port,
            String expected,
            String host,
            List<String> args,
          })
        >[];
    var index = 0;
    while (index < fields.length - 1) {
      final cwd = fields[index++];
      final port = fields[index++];
      final expected = fields[index++];
      final host = fields[index++];
      final count = int.parse(fields[index++]);
      final args = fields.sublist(index, index + count);
      index += count;
      result.add((
        cwd: cwd,
        port: port,
        expected: expected,
        host: host,
        args: args,
      ));
    }
    return result;
  }

  test('runs from root and package with isolated port', () async {
    final ports = <String>[];
    for (final cwd in [root, '$root/apps/auravibes_server']) {
      final result = await runScript([], cwd);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final call = calls().last;
      expect(call.cwd, '$root/apps/auravibes_server');
      expect(call.args, [
        'dart',
        'test',
        'test/integration',
        '--reporter=compact',
      ]);
      expect(call.port, call.expected);
      expect(call.host, 'localhost');
      ports.add(call.port);
    }
    expect(ports[0], ports[1]);
  });

  test('preserves arguments and test exit', () async {
    environment['TEST_EXIT'] = '17';
    const args = [
      'test/integration/a test.dart',
      '--name',
      'some test',
      '--reporter=expanded',
    ];
    final result = await runScript(args);
    expect(result.exitCode, 17);
    expect(calls().last.args, ['dart', 'test', ...args]);
  });

  test('flags only keep default test directory', () async {
    expect((await runScript(['--name', 'some test'])).exitCode, 0);
    expect(calls().last.args, [
      'dart',
      'test',
      'test/integration',
      '--name',
      'some test',
    ]);
  });

  test('options before path do not expand selection', () async {
    const args = ['--name', 'some test', 'test/integration/only.dart'];
    expect((await runScript(args)).exitCode, 0);
    expect(calls().last.args, ['dart', 'test', ...args]);
  });

  test('value options do not become test paths', () async {
    const args = [
      '--coverage-path',
      'coverage.lcov',
      '--suite-load-timeout',
      '2m',
      '-c',
      'kernel',
    ];
    expect((await runScript(args)).exitCode, 0);
    expect(calls().last.args, ['dart', 'test', 'test/integration', ...args]);
  });

  test('credential failure does not start tests', () async {
    environment['CREDENTIAL_EXIT'] = '2';
    expect((await runScript()).exitCode, 2);
    expect(calls(), hasLength(1));
  });

  test('unavailable docker database and wrong port stop before dart', () async {
    for (final entry in {
      'DOCKER_EXIT': '1',
      'DATABASE_EXIT': '1',
      'PORT_OVERRIDE': '127.0.0.1:1',
    }.entries) {
      environment[entry.key] = entry.value;
      final result = await runScript();
      expect(result.exitCode, 2, reason: entry.key);
      expect(log.existsSync(), isFalse);
      expect(
        '${result.stdout}${result.stderr}',
        isNot(contains('docker-private-detail')),
      );
      environment.remove(entry.key);
    }
  });

  test('wrong invocation location fails', () async {
    final outside = Directory.systemTemp.createTempSync('server-outside-');
    addTearDown(() => outside.deleteSync(recursive: true));
    final result = await runScript([], outside.path);
    expect(result.exitCode, isNot(0));
    expect(log.existsSync(), isFalse);
  });

  test('worktrees use distinct compose identities and scoped ports', () async {
    Future<List<String>> identity(String path) async {
      const command =
          r'source "$1"; echo "$AURAVIBES_SERVER_PROJECT '
          r'$AURAVIBES_SERVER_TEST_POSTGRES_PORT"';
      final result = await Process.run('bash', [
        '-c',
        command,
        'identity',
        '$sourceRoot/scripts/serverpod_worktree_env.sh',
      ], workingDirectory: path);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      return (result.stdout as String).trim().split(' ');
    }

    final other = Directory.systemTemp.createTempSync('server-other-');
    addTearDown(() => other.deleteSync(recursive: true));
    final git = await Process.run('git', ['init', '-q', other.path]);
    expect(git.exitCode, 0, reason: '${git.stderr}');
    final first = await identity(root);
    final second = await identity(other.path);
    expect(first[0], isNot(second[0]));
    for (final port in [first[1], second[1]]) {
      expect(int.parse(port), inInclusiveRange(10000, 19999));
    }
  });
}
