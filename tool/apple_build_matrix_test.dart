import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

String step(String workflow, String name) =>
    workflow.split('      - name: $name\n')[1].split('\n      - name:')[0];

void checkAppleBuild(String workflow) {
  final configure = step(workflow, '🏗️ Configure macOS Build');
  final build = step(workflow, '🏗️ Build macOS (No Codesign)');
  final ios = step(workflow, '🏗️ Build iOS (No Codesign)');
  final result = step(workflow, 'Check macOS build result');
  expect(configure, contains('continue-on-error: true'));
  expect(build, contains('continue-on-error: true'));
  expect(build, contains("steps.macos_configure.outcome == 'success'"));
  expect(ios, contains("matrix.platform == 'apple'"));
  expect(result, contains("steps.macos_configure.outcome == 'failure'"));
  expect(result, contains("steps.macos_build.outcome == 'failure'"));
  expect(result, contains('run: exit 1'));
}

void main() {
  final workflow = File('.github/workflows/build-matrix.yml')
      .readAsStringSync();

  test('macOS failure does not skip iOS and still fails the job', () {
    checkAppleBuild(workflow);
    expect(
      () =>
          checkAppleBuild(workflow.replaceFirst('run: exit 1', 'run: exit 0')),
      throwsA(isA<TestFailure>()),
    );
  });

  test('platform selection', () {
    final script = workflow
        .split('        run: |\n')[1]
        .split('\n\n  build:')[0]
        .split('\n')
        .map((line) => line.substring(10))
        .join('\n')
        .replaceAll(r' >> "$GITHUB_OUTPUT"', '');
    for (final entry in <List<List<String>>>[
      [
        ['ios', 'macos', 'web'],
        ['apple', 'web'],
      ],
      [
        ['ios', 'web'],
        ['ios', 'web'],
      ],
      [
        ['macos'],
        ['macos'],
      ],
      [
        ['web'],
        ['web'],
      ],
    ]) {
      final result = Process.runSync(
        'bash',
        ['-c', script],
        environment: {'PLATFORMS': jsonEncode(entry[0])},
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        jsonDecode(
          (result.stdout as String).trim().replaceFirst('platforms=', ''),
        ),
        entry[1],
      );
    }
  });
}
