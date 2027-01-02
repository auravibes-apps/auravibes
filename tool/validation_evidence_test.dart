import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'validation_evidence.dart';

void main() {
  late Directory temp;
  late String root;
  late Map<String, String> environment;

  void git(List<String> args) {
    final result = Process.runSync(
      'git',
      ['-C', root, ...args],
      environment: {
        'GIT_AUTHOR_NAME': 'Fixture',
        'GIT_AUTHOR_EMAIL': 'fixture@example.invalid',
        'GIT_COMMITTER_NAME': 'Fixture',
        'GIT_COMMITTER_EMAIL': 'fixture@example.invalid',
        'GIT_AUTHOR_DATE': '2026-01-01T00:00:00Z',
        'GIT_COMMITTER_DATE': '2026-01-01T00:00:00Z',
      },
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
  }

  ProcessResult cli(List<String> args) => Process.runSync(
    Platform.resolvedExecutable,
    [p.absolute('tool/validation_evidence.dart'), ...args],
    workingDirectory: root,
    environment: environment,
  );

  setUp(() {
    temp = Directory.systemTemp.createTempSync('evidence-test-');
    root = p.join(temp.path, 'repo');
    Directory(root).createSync();
    File(p.join(root, 'tracked.txt')).writeAsStringSync('original\n');
    git(['init', '-q', '--object-format=sha1']);
    git(['config', 'user.name', 'Fixture']);
    git(['config', 'user.email', 'fixture@example.invalid']);
    git(['config', 'core.autocrlf', 'false']);
    git(['config', 'commit.gpgsign', 'false']);
    git(['add', '.']);
    git(['commit', '-qm', 'fixture']);
    environment = {
      'XDG_STATE_HOME': p.join(temp.path, 'state'),
      'LOCALAPPDATA': p.join(temp.path, 'state'),
    };
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test(
    'Python SQLite evidence is listed, required, reused and invalidated',
    () {
      final source = repositoryContext(root);
      final state = p.join(
        temp.path,
        'state',
        'auravibes',
        'validation-evidence',
      );
      final key = defaultStorePath(root).split(Platform.pathSeparator).last;
      final store = p.join(state, key);
      Directory(state).createSync(recursive: true);
      File(p.absolute('tool/fixtures/validation_evidence/python_store.sqlite3'))
          .copySync(store);
      final listed = cli(['list', '--json']);
      expect(listed.exitCode, 0, reason: '${listed.stderr}');
      final rows = (jsonDecode(listed.stdout as String) as List)
          .cast<Map<String, dynamic>>();
      expect(rows, hasLength(1));
      final id = rows.single['id'];
      expect(id, '27160323b9074edd9b211f65b409ad84');
      expect(rows.single['head'], source.head);
      expect(rows.single['fingerprint'], source.fingerprint);
      expect(rows.single['command'], ['python3', '-c', 'pass']);
      expect(rows.single['stale'], false);

      final required = cli([
        'require',
        '--toolchain-version',
        'fixture',
        '--json',
        '--',
        'python3',
        '-c',
        'pass',
      ]);
      expect(required.exitCode, 0, reason: '${required.stderr}');
      expect((jsonDecode(required.stdout as String) as Map)['id'], id);
      final reused = cli([
        'run',
        '--reuse',
        '--toolchain-version',
        'fixture',
        '--json',
        '--',
        'python3',
        '-c',
        'pass',
      ]);
      expect(reused.exitCode, 0, reason: '${reused.stderr}');
      final reusedRow = jsonDecode(reused.stdout as String) as Map;
      expect(reusedRow['id'], id);
      expect(reusedRow['reused'], true);
      final listedAgain = cli(['list', '--json']);
      expect(listedAgain.exitCode, 0, reason: '${listedAgain.stderr}');
      expect(jsonDecode(listedAgain.stdout as String), hasLength(1));
      if (!Platform.isWindows) {
        expect(File(store).statSync().mode & 0x1ff, 0x180);
        expect(Directory(state).statSync().mode & 0x1ff, 0x1c0);
      }
      File(p.join(root, 'tracked.txt')).writeAsStringSync('changed');
      expect(
        cli([
          'require',
          '--toolchain-version',
          'fixture',
          '--',
          'python3',
          '-c',
          'pass',
        ]).exitCode,
        isNot(0),
      );
    },
  );

  test('failure and changed source never satisfy require', () {
    final failing = ['false'];
    expect(
      cli(['run', '--toolchain-version', 'fixture', '--', ...failing]).exitCode,
      isNot(0),
    );
    expect(
      cli(['require', '--toolchain-version', 'fixture', '--', ...failing])
          .exitCode,
      isNot(0),
    );
    final changed = ['sh', '-c', 'printf changed > tracked.txt'];
    final result = cli([
      'run',
      '--toolchain-version',
      'fixture',
      '--',
      ...changed,
    ]);
    expect(result.exitCode, isNot(0));
    expect(result.stdout, contains('INCOMPLETE'));
  });

  test('fingerprints change for untracked, renamed, and deleted files', () {
    final original = repositoryContext(root);
    expect(repositoryContext(root).fingerprint, original.fingerprint);
    File(p.join(root, 'untracked')).writeAsStringSync('new');
    expect(repositoryContext(root).fingerprint, isNot(original.fingerprint));
    File(p.join(root, 'untracked')).deleteSync();
    git(['mv', 'tracked.txt', 'renamed.txt']);
    expect(repositoryContext(root).fingerprint, isNot(original.fingerprint));
    git(['reset', '--hard', '-q', 'HEAD']);
    File(p.join(root, 'tracked.txt')).deleteSync();
    expect(repositoryContext(root).fingerprint, isNot(original.fingerprint));
  });

  test('newer failed evidence overrides an earlier success', () {
    final command = ['true'];
    expect(
      cli(['run', '--toolchain-version', 'fixture', '--', ...command]).exitCode,
      0,
    );
    final source = repositoryContext(root);
    final key = p.basename(defaultStorePath(root));
    openStore(
        p.join(temp.path, 'state', 'auravibes', 'validation-evidence', key),
      )
      ..execute(
        '''
INSERT INTO validation_evidence
      (id,started_at,command_json,working_directory,package,head,fingerprint,toolchain_version,status,exit_code,reuse_allowed)
      VALUES ('failure','9999-01-01T00:00:00+00:00','["true"]','.','.',?,?, 'fixture','failure',1,1)''',
        [source.head, source.fingerprint],
      )
      ..close();
    expect(
      cli(['require', '--toolchain-version', 'fixture', '--', ...command])
          .exitCode,
      isNot(0),
    );
    final result = cli(['list', '--json']);
    final rows = (jsonDecode(result.stdout as String) as List)
        .cast<Map<String, dynamic>>();
    expect(rows.first['status'], 'failure');
    expect(rows.first['stale'], false);
  });

  test('redacts secrets and forbids reuse of redacted commands', () {
    final command = sanitizeCommand([
      '--token',
      'secret',
      '--dart-define=API_KEY=private',
      '{"apiKey":"private","mode":"safe"}',
      'https://user:pass@example.invalid/?token=secret',
    ]);
    expect(command.join(' '), isNot(contains('private')));
    expect(command.join(' '), isNot(contains('secret')));
    expect(command.join(' '), isNot(contains('user:pass')));
    final result = cli([
      'run',
      '--toolchain-version',
      'fixture',
      '--json',
      '--',
      'true',
      '--token',
      'secret',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final row = jsonDecode(result.stdout as String) as Map;
    expect(row['reuse_allowed'], 0);
    expect(
      cli([
        'require',
        '--toolchain-version',
        'fixture',
        '--',
        'true',
        '--token',
        'secret',
      ]).exitCode,
      isNot(0),
    );
  });

  test('timeout never produces a passing record', () {
    final command = ['tail', '-f', '/dev/null'];
    final result = cli([
      'run',
      '--timeout',
      '0.1',
      '--toolchain-version',
      'fixture',
      '--',
      ...command,
    ]);
    expect(result.exitCode, 124, reason: '${result.stderr}');
    expect(result.stdout, contains('INCOMPLETE'));
    expect(
      cli(['require', '--toolchain-version', 'fixture', '--', ...command])
          .exitCode,
      isNot(0),
    );
  }, skip: Platform.isWindows);

  test('interruption is recorded as cancelled', () async {
    final process = await Process.start(
      Platform.resolvedExecutable,
      [
        p.absolute('tool/validation_evidence.dart'),
        'run',
        '--toolchain-version',
        'fixture',
        '--',
        'sh',
        '-c',
        r'printf "ready\n"; exec tail -f /dev/null',
      ],
      workingDirectory: root,
      environment: environment,
    );
    final lines = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    final output = <String>[];
    final completed = lines.listen((line) {
      output.add(line);
      if (line == 'ready') process.kill(ProcessSignal.sigint);
    }).asFuture<void>();
    expect(await process.exitCode.timeout(const Duration(seconds: 30)), 130);
    await completed;
    expect(output.join('\n'), contains('CANCELLED'));
  }, skip: Platform.isWindows);
}
