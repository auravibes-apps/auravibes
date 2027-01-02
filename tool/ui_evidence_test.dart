import 'dart:convert';
import 'dart:io';

void main() {
  final temp = Directory.systemTemp.createTempSync('ui_evidence_test_');
  final script = File('tool/ui_evidence.dart').absolute.path;
  final packages = File('tool/standalone_package_config.json').absolute.path;
  final variables = {
    'RUNNER_TEMP': temp.path,
    'FIRST_CHAT_BASELINE_SHA': 'base',
    'FIRST_CHAT_FEATURE_SHA': 'feature',
    'VERIFICATION_BASELINE_SHA': 'base',
    'VERIFICATION_FEATURE_SHA': 'feature',
    'GITHUB_SHA': 'feature',
    'BASELINE_OUTCOME': 'success',
    'FEATURE_OUTCOME': 'success',
    'PREPARE_OUTCOME': 'success',
    'NEEDS_PATCH': 'false',
  };
  void expect(bool condition, String message) {
    if (!condition) throw StateError(message);
  }

  File write(String path, String contents) {
    final file = File('${temp.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(contents);
    return file;
  }

  ProcessResult run(String mode, {String? cwd}) => Process.runSync(
    Platform.resolvedExecutable,
    ['--packages=$packages', script, mode],
    workingDirectory: cwd,
    environment: variables,
  );
  Map<String, dynamic> read(String path) =>
      jsonDecode(File('${temp.path}/$path').readAsStringSync())
          as Map<String, dynamic>;
  try {
    for (final phase in ['before', 'after']) {
      final revision = phase == 'before' ? 'base' : 'feature';
      for (final suffix in [
        'IntroRoute-duo_closed-light',
        'Intro-Chooser-en-mobile',
        'ConversationRoute-duo_closed-light',
      ]) {
        final guide = suffix.startsWith('IntroRoute');
        final conversation = suffix.startsWith('ConversationRoute');
        final path = 'issue-1527-ui-evidence/$phase-raw/prefix-$suffix';
        write('$path.png', 'abc');
        write(
          '$path.json',
          jsonEncode({
            'name': suffix,
            'sourceFingerprint': revision,
            'route': conversation ? '/workspaces/1/chats/2' : '/intro',
            'viewport': guide || conversation ? [466.0, 678.0] : [360.0, 640.0],
            'textScale': guide || conversation ? 1.0 : 1.8,
            'locale': 'en',
            'renderer': 'Flutter widget-test Skia, linux',
            'fonts': [
              {'family': 'Inter'},
              {'family': 'Roboto'},
              {'family': 'MaterialIcons'},
            ],
          }),
        );
      }
    }
    expect(run('first-chat').exitCode == 0, 'first-chat packaging failed');
    final first = read('issue-1527-ui-evidence/capture-manifest.json');
    expect(
      (first['captures'] as List).length == 6,
      'wrong first-chat selection',
    );
    expect(
      File('${temp.path}/issue-1527-ui-evidence/before-first-chat.png')
              .readAsStringSync() ==
          'abc',
      'wrong copied image',
    );
    File(
      '${temp.path}/issue-1527-ui-evidence/before-raw/prefix-IntroRoute-duo_closed-light.json',
    ).deleteSync();
    expect(run('first-chat').exitCode != 0, 'missing sidecar accepted');
    expect(
      !File('${temp.path}/issue-1527-ui-evidence/capture-manifest.json')
          .existsSync(),
      'stale first-chat manifest survived',
    );

    for (final root in [
      'issue-1446-screenshots',
      'scoped-verification-evidence',
    ]) {
      for (final phase in ['before', 'after']) {
        final revision = phase == 'before' ? 'base' : 'feature';
        write('$root/$phase/capture.png', 'abc');
        write(
          '$root/$phase/capture.json',
          jsonEncode({'stage': phase, 'sourceFingerprint': revision}),
        );
      }
    }
    write('issue-1446-screenshots/baseline-sha.txt', 'base\n');
    expect(run('labels').exitCode == 0, 'labels manifest failed');
    final label = read('issue-1446-screenshots/capture-manifest.json');
    final captures = (label['captures'] as List).cast<Map<String, dynamic>>();
    expect(
      captures.length == 2 && captures.first['png'] == 'before/capture.png',
      'wrong capture selection',
    );
    expect(
      captures.first['pngSha256'] ==
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      'wrong SHA-256',
    );
    expect(
      (captures.first['render'] as Map)['sourceFingerprint'] == 'base',
      'wrong metadata',
    );
    write(
      'issue-1446-screenshots/after/capture.json',
      '{"stage":"after","sourceFingerprint":"wrong"}',
    );
    expect(run('labels').exitCode != 0, 'wrong provenance accepted');
    expect(
      !File('${temp.path}/issue-1446-screenshots/capture-manifest.json')
          .existsSync(),
      'stale labels manifest survived',
    );
    File('${temp.path}/issue-1446-screenshots/before/capture.png').deleteSync();
    write(
      'issue-1446-screenshots/after/capture.json',
      '{"stage":"after","sourceFingerprint":"feature"}',
    );
    expect(run('labels').exitCode != 0, 'missing capture accepted');
    write('scoped-verification-evidence/generated-and-format.patch', 'abc');
    expect(run('scoped').exitCode == 0, 'scoped manifest failed');
    expect(
      read(
            'scoped-verification-evidence/capture-manifest.json',
          )['generatedPatchSha256'] ==
          captures.first['pngSha256'],
      'wrong patch hash',
    );
    File('${temp.path}/scoped-verification-evidence/after/capture.json')
        .deleteSync();
    expect(run('scoped').exitCode != 0, 'missing scoped sidecar accepted');
    File('${temp.path}/scoped-verification-evidence/after/capture.png')
        .deleteSync();
    expect(run('scoped').exitCode != 0, 'missing scoped capture accepted');

    final repo = Directory('${temp.path}/repo')..createSync();
    void git(List<String> args) {
      final result = Process.runSync('git', args, workingDirectory: repo.path);
      if (result.exitCode != 0) throw StateError('git $args: ${result.stderr}');
    }

    git(['init', '-q']);
    git(['config', 'user.name', 'Test']);
    git(['config', 'user.email', 'test@example.com']);
    write('repo/allowed', 'one');
    write('repo/unrelated', 'one');
    git(['add', '.']);
    git(['commit', '-qm', 'base']);
    final baseline =
        (Process.runSync('git', [
                  'rev-parse',
                  'HEAD',
                ], workingDirectory: repo.path).stdout
                as String)
            .trim();
    write('repo/allowed', 'two');
    git(['add', 'allowed']);
    git(['commit', '-qm', 'feature']);
    write('scoped-verification-generated-paths', '');
    variables['VERIFICATION_BASELINE_SHA'] = baseline;
    write('repo/allowed', 'three');
    expect(
      run('lint-paths', cwd: repo.path).exitCode == 0,
      'allowed path rejected',
    );
    write('repo/unrelated', 'two');
    expect(
      run('lint-paths', cwd: repo.path).exitCode != 0,
      'unrelated path accepted',
    );
    write('scoped-verification-generated-paths', 'unrelated\x00');
    expect(
      run('lint-paths', cwd: repo.path).exitCode == 0,
      'generated path rejected',
    );
  } finally {
    temp.deleteSync(recursive: true);
  }
}
