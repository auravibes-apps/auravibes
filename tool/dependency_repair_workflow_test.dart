import 'dart:io';

import 'package:test/test.dart';

ProcessResult command(
  String executable,
  List<String> args,
  Directory cwd, {
  Map<String, String>? environment,
  bool check = true,
}) {
  final result = Process.runSync(
    executable,
    args,
    workingDirectory: cwd.path,
    environment: environment,
  );
  if (check) {
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  }
  return result;
}

void main() {
  test('repair pushes changes, dispatches CI, and stops on resolution failure', () {
    final root = Directory.systemTemp.createTempSync('dependency-repair-');
    addTearDown(() => root.deleteSync(recursive: true));
    final remote = Directory('${root.path}/remote.git');
    final work = Directory('${root.path}/work');
    command('git', ['init', '--bare', remote.path], root);
    command('git', ['clone', remote.path, work.path], root);
    command('git', ['config', 'user.name', 'Fixture'], work);
    command('git', ['config', 'user.email', 'fixture@example.invalid'], work);
    Directory('${work.path}/.vscode').createSync();
    File('${work.path}/.vscode/settings.json').writeAsStringSync('{}\n');
    final lockfile = File('${work.path}/pubspec.lock')
      ..writeAsStringSync('packages: {}\n');
    command('git', ['add', '.'], work);
    command('git', ['commit', '-m', 'fixture'], work);
    command('git', ['push', 'origin', 'HEAD:refs/heads/fixture'], work);

    final output = File('${root.path}/output');
    final env = {'GITHUB_OUTPUT': output.path, 'PR_HEAD_REF': 'fixture'};
    final workflow = File('.github/workflows/lockfiles.yml').readAsStringSync();
    final script = workflow
        .split(
          r'          PR_HEAD_REF: ${{ github.event.pull_request.head.ref }}'
          '\n        run: |\n',
        )[1]
        .split('\n\n  dispatch-ci:')[0]
        .split('\n')
        .map((line) => line.length < 10 ? '' : line.substring(10))
        .join('\n');
    String pushedLockfile() =>
        command('git', [
              '--git-dir',
              remote.path,
              'show',
              'fixture:pubspec.lock',
            ], root).stdout
            as String;

    lockfile.writeAsStringSync('packages: {}\nsdks: {}\n');
    command('bash', ['-e', '-c', script], work, environment: env);
    expect(output.readAsStringSync(), contains('changed=true'));
    expect(pushedLockfile(), 'packages: {}\nsdks: {}\n');
    expect(workflow, contains("needs.repair.outputs.changed == 'true'"));

    final fakeBin = Directory('${root.path}/bin')..createSync();
    final fakeGh = File('${fakeBin.path}/gh')
      ..writeAsStringSync(
        '#!/bin/sh\nprintf "%s\\n" "\$*" > "\$DISPATCH_RECORD"\n',
      );
    command('chmod', ['755', fakeGh.path], root);
    final dispatch = workflow
        .split('        run: gh workflow run ')[1]
        .split('\n')[0];
    command(
      'bash',
      ['-e', '-c', 'gh workflow run $dispatch'],
      work,
      environment: {
        ...env,
        'PATH':
            '${fakeBin.path}${Platform.isWindows ? ';' : ':'}${Platform.environment['PATH']}',
        'GITHUB_REPOSITORY': 'fixture/repo',
        'DISPATCH_RECORD': '${root.path}/dispatch',
      },
    );
    expect(
      File('${root.path}/dispatch').readAsStringSync(),
      contains('--repo fixture/repo --ref fixture'),
    );

    output.writeAsStringSync('');
    command('bash', ['-e', '-c', script], work, environment: env);
    expect(output.readAsStringSync(), contains('changed=false'));

    expect(
      workflow.indexOf('Melos Bootstrap'),
      lessThan(workflow.indexOf('Commit dependency repair')),
    );
    final package = Directory('${work.path}/package')..createSync();
    File('${package.path}/pubspec.yaml').writeAsStringSync(
      "name: dependency_fixture\nenvironment:\n  sdk: '>=3.0.0 <4.0.0'\n"
      "dependencies:\n  collection: '<1.0.0'\n",
    );
    File('${work.path}/pubspec.yaml').writeAsStringSync(
      "name: fixture\nenvironment:\n  sdk: '>=3.0.0 <4.0.0'\n"
      'dependencies:\n  collection: ^1.19.0\n'
      '  dependency_fixture:\n    path: package\n',
    );
    final failed = command(
      'bash',
      ['-e', '-c', '"\$DART_PATH" pub get --offline\n$script'],
      work,
      environment: {...env, 'DART_PATH': Platform.resolvedExecutable},
      check: false,
    );
    expect(failed.exitCode, isNot(0));
    expect(failed.stderr, contains('version solving failed'));
    expect(pushedLockfile(), 'packages: {}\nsdks: {}\n');

    lockfile.writeAsStringSync('broken fixture\n');
    final brokenScript = script.replaceFirst(
      'git push origin',
      'false # git push origin',
    );
    final broken = command(
      'bash',
      ['-e', '-c', brokenScript],
      work,
      environment: env,
      check: false,
    );
    expect(broken.exitCode, isNot(0));
    expect(pushedLockfile(), 'packages: {}\nsdks: {}\n');
  });
}
