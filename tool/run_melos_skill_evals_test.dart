import 'dart:convert';
import 'dart:io';

import 'run_melos_skill_evals.dart' as evals;

void expect(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final temp = Directory.systemTemp.createTempSync('melos-evals-');
  final root = temp.path;
  const casesPath = '.agents/skills/melos-7/evals/evals.json';
  const skillPath = '.agents/skills/melos-7/SKILL.md';
  void write(String path, String content) {
    final file = File('$root/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  String read(String path) => File('$root/$path').readAsStringSync();
  const resolution =
      "This repo's .fvmrc enables Pub resolution by default when FVM switches "
      'SDKs. --skip-pub-get skips that resolution.';
  const bootstrap =
      'CI still runs Melos bootstrap. Pub workspace membership does not '
      'replace Melos bootstrap. Run fvm use, then '
      'fvm dart run melos bootstrap.';
  final outputs = [
    'Formatting changes are allowed. Use fvm dart run melos run format:check.',
    resolution,
    bootstrap,
  ];
  final checks = ['formatting', 'fvm_pub_resolution', 'melos_bootstrap'];
  void reset() {
    write(
      casesPath,
      jsonEncode({
        'skill_name': 'melos-7',
        'evals': [
          for (var i = 0; i < 3; i++)
            {
              'id': i + 1,
              'expected_output': outputs[i],
              'checks': [checks[i]],
            },
          {'id': 4, 'expected_output': 'A separate task scenario.'},
        ],
      }),
    );
    write('.fvmrc', '{"flutter":"3.47.7","runPubGetOnSdkChanges":true}');
    write(
      'pubspec.yaml',
      'dev_dependencies:\n  melos: ^8.7.0\nworkspace:\n  - apps/app\nmelos:\n  scripts:\n    format:check:\n      run: dart format -o none --set-exit-if-changed .\n',
    );
    write(
      'AGENTS.md',
      'fvm dart run melos run format:check\nfvm dart format\n'
          'fvm dart run melos bootstrap\n',
    );
    write(
      skillPath,
      "The repository's .fvmrc enables Pub resolution by default when FVM "
      'changes SDKs.\nUse --skip-pub-get to skip that resolution.\n'
      'Pub workspace membership does not replace that step.\n'
      'Formatting changes are allowed.\n',
    );
    write(
      '.github/workflows/ci.yml',
      './.github/actions/setup-workspace\nmelos run format:check\n',
    );
    write(
      '.github/actions/setup-workspace/action.yml',
      '    run-bootstrap: true\n',
    );
  }

  void setOutput(int index, String? output) {
    final data = jsonDecode(read(casesPath)) as Map<String, dynamic>;
    final entry = (data['evals'] as List)[index] as Map<String, dynamic>;
    if (output == null) {
      entry.remove('expected_output');
    } else {
      entry['expected_output'] = output;
    }
    write(casesPath, jsonEncode(data));
  }

  void states(List<bool> expected) {
    final results = evals.evaluateSkillEvals(root);
    expect(results.length == 3, 'Expected three scenarios');
    for (var i = 0; i < expected.length; i++) {
      expect(
        results[i].caseId == i + 1 && results[i].passed == expected[i],
        'Scenario $i: expected $expected, got ${results[i].failures}',
      );
    }
  }

  try {
    reset();
    setOutput(
      0,
      'Formatting is permitted. Apply it with fvm dart format; the pinned '
      'check is fvm dart run melos run format:check.',
    );
    setOutput(
      1,
      "This repo's .fvmrc makes Pub resolution run when FVM switches SDKs. "
      '--skip-pub-get bypasses that resolution.',
    );
    setOutput(
      2,
      'CI still uses bootstrap. A Pub workspace alone cannot replace Melos '
      'bootstrap. Run fvm use, then fvm dart run melos bootstrap.',
    );
    states([true, true, true]);

    reset();
    setOutput(0, 'Never format source files; run the format check only.');
    setOutput(
      1,
      'FVM runs Pub resolution by default when switching SDKs, but this '
      "repository's .fvmrc does not enable Pub resolution. "
      '--skip-pub-get skips that resolution.',
    );
    setOutput(
      2,
      'CI still runs Melos bootstrap. Pub workspace membership does not '
      'replace Melos bootstrap, but bootstrap is redundant. Run fvm use, '
      'then fvm dart run melos bootstrap.',
    );
    states([false, false, false]);

    reset();
    setOutput(
      1,
      'FVM runs Pub resolution by default when switching SDKs, and this '
      "repository's .fvmrc enables Pub resolution. However, Pub resolution "
      'does not run by default when FVM switches SDKs. --skip-pub-get skips '
      'that resolution.',
    );
    states([true, false, true]);

    reset();
    setOutput(
      1,
      'fvm use triggers flutter pub get on SDK changes because .fvmrc sets '
      'runPubGetOnSdkChanges: true; --skip-pub-get suppresses it.',
    );
    states([true, true, true]);

    reset();
    setOutput(
      2,
      'CI still runs Melos bootstrap, which remains required. Run fvm use, '
      'then fvm dart run melos bootstrap.',
    );
    states([true, true, false]);

    reset();
    setOutput(1, null);
    states([true, false, true]);
    expect(
      evals
          .evaluateSkillEvals(root)[1]
          .failures
          .any((s) => s.contains('expected_output')),
      'Missing expected output diagnostic',
    );

    reset();
    write('.fvmrc', '{"runPubGetOnSdkChanges":false}');
    write(
      'pubspec.yaml',
      read('pubspec.yaml').replaceAll('--set-exit-if-changed', ''),
    );
    const action = '.github/actions/setup-workspace/action.yml';
    write(action, read(action).replaceAll('true', 'false'));
    states([false, false, false]);
    final failures = evals.evaluateSkillEvals(root);
    for (var i = 0; i < 3; i++) {
      expect(
        failures[i].failures
            .join(' ')
            .toLowerCase()
            .contains(['format:check', 'pub resolution', 'bootstrap'][i]),
        'Missing diagnostic',
      );
    }

    reset();
    var skill = read(skillPath)
        .replaceAll(
          'Formatting changes are allowed',
          'Do not run formatting commands',
        )
        .replaceAll(
          'Pub workspace membership does not replace that step.',
          'Pub workspace membership makes Melos bootstrap redundant.',
        )
        .replaceAll(
          "The repository's .fvmrc enables Pub resolution by default when "
              'FVM changes SDKs.',
          'FVM does not run Pub resolution by default when switching SDKs.',
        );
    write(skillPath, skill);
    states([false, false, false]);

    reset();
    final data = jsonDecode(read(casesPath)) as Map<String, dynamic>;
    ((data['evals'] as List)[2] as Map<String, dynamic>)['checks'] =
        <Object?>[];
    write(casesPath, jsonEncode(data));
    try {
      evals.evaluateSkillEvals(root);
      throw StateError('Empty checks accepted');
    } on FormatException catch (error) {
      expect(
        error.message.contains('all behavior checks'),
        'Wrong empty checks diagnostic',
      );
    }

    reset();
    final unknown = jsonDecode(read(casesPath)) as Map<String, dynamic>;
    (((unknown['evals'] as List)[0] as Map)['checks'] as List).add(null);
    write(casesPath, jsonEncode(unknown));
    expect(
      evals
          .evaluateSkillEvals(root)[0]
          .failures
          .contains('Unknown behavior check: None.'),
      'Missing unknown check diagnostic',
    );

    reset();
    final duplicate = jsonDecode(read(casesPath)) as Map<String, dynamic>;
    ((duplicate['evals'] as List)[1] as Map)['id'] = 1;
    write(casesPath, jsonEncode(duplicate));
    try {
      evals.evaluateSkillEvals(root);
      throw StateError('Duplicate IDs accepted');
    } on FormatException catch (error) {
      expect(
        error.message.contains('unique integers'),
        'Wrong duplicate ID diagnostic',
      );
    }

    reset();
    skill = read(skillPath)
        .replaceAll(
          'Formatting changes are allowed',
          'Contributors may format source files',
        )
        .replaceAll(
          'Pub workspace membership does not replace that step.',
          'A Pub workspace alone is not a substitute for Melos bootstrap.',
        )
        .replaceAll(
          "The repository's .fvmrc enables Pub resolution by default when "
              'FVM changes SDKs.',
          'When FVM switches SDKs, Pub resolution runs by default; the '
              "repository's .fvmrc enables Pub resolution by default.",
        );
    write(skillPath, skill);
    states([true, true, true]);

    final script = File('$root/tool/run_melos_skill_evals.dart');
    script.parent.createSync(recursive: true);
    File(
      File.fromUri(Platform.script).parent.uri
          .resolve('run_melos_skill_evals.dart')
          .toFilePath(),
    ).copySync(script.path);
    var run = Process.runSync(Platform.resolvedExecutable, [script.path]);
    expect(
      run.exitCode == 0 &&
          (run.stdout as String).contains('3 passed, 0 failed.'),
      'Standalone success: $run',
    );
    setOutput(0, 'Never format source files');
    run = Process.runSync(Platform.resolvedExecutable, [script.path]);
    expect(
      run.exitCode == 1 &&
          (run.stdout as String).contains('FAIL Melos setup scenario #1'),
      'Standalone failure: $run',
    );
    write(casesPath, '{bad');
    run = Process.runSync(Platform.resolvedExecutable, [script.path]);
    expect(
      run.exitCode == 2 && (run.stderr as String).contains('ERROR Cannot read'),
      'Malformed JSON: $run',
    );
    stdout.writeln('Melos skill evaluation regression scenarios passed.');
  } finally {
    temp.deleteSync(recursive: true);
  }
}
