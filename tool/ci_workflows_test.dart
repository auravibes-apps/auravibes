import 'dart:io';

import 'package:test/test.dart';

String read(String name) => File('.github/workflows/$name').readAsStringSync();

Map<String, String> jobs(String source) {
  final body = source.split('\njobs:\n')[1];
  final matches = RegExp(
    r'^  ([A-Za-z0-9_-]+):\n',
    multiLine: true,
  ).allMatches(body).toList();
  return {
    for (var i = 0; i < matches.length; i++)
      matches[i].group(1)!: body.substring(
        matches[i].end,
        i + 1 < matches.length ? matches[i + 1].start : body.length,
      ),
  };
}

Set<String> needs(String body) {
  final match = RegExp(
    r'^    needs:\s*(.*)$',
    multiLine: true,
  ).firstMatch(body);
  return match == null
      ? {}
      : RegExp('[A-Za-z0-9_-]+')
            .allMatches(match.group(1)!)
            .map((match) => match.group(0)!)
            .toSet();
}

void checkGate(String source, String gate) {
  final bodies = jobs(source);
  expect(
    needs(bodies[gate]!),
    bodies.keys.toSet()..removeAll({gate, 'test-timings'}),
  );
  for (final result in ['failure', 'cancelled']) {
    expect(bodies[gate], contains("contains(needs.*.result, '$result')"));
  }
}

void checkScheduledValidation(String source) {
  const call = 'uses: ./.github/workflows/ci.yml\n    secrets: inherit';
  final bodies = jobs(source);
  expect(source, contains('\n  schedule:\n'));
  expect(bodies['full'], contains(call));
  expect(needs(bodies['full']!), {'gate'});
  expect(
    bodies['full'],
    contains(r"    if: ${{ needs.gate.outputs.run == 'true' }}"),
  );
  expect(
    bodies['gate'],
    contains(
      r'if [ "$GITHUB_EVENT_NAME" = schedule ] && '
      r'[ "$last_green" = "$GITHUB_SHA" ]; then',
    ),
  );
}

void checkReleaseValidation(String source) {
  const call = 'uses: ./.github/workflows/ci.yml\n    secrets: inherit';
  final bodies = jobs(source);
  expect(bodies['full-validation'], contains(call));
  final release = bodies['release']!;
  expect(needs(release), {'full-validation'});
  expect(
    release,
    matches(
      RegExp(
        r"^    if: contains\(github\.event\.head_commit\.message, 'chore\(release\)'\)$",
        multiLine: true,
      ),
    ),
  );
  expect(release, contains('tag_name: auravibes_app-v'));
}

void checkFullValidation(String source) {
  checkGate(source, 'full-validation-success');
  expect(
    jobs(source)['full-validation-success'],
    contains(
      r"if: ${{ contains(needs.*.result, 'failure') || "
      "contains(needs.*.result, 'cancelled') || "
      "contains(needs.*.result, 'skipped') }}"
      '\n        run: exit 1',
    ),
  );
}

void main() {
  test('pull request gate covers every job without secrets', () {
    final workflow = read('pr.yml');
    checkGate(workflow, 'ci-success');
    expect(workflow, contains('    name: ci success\n'));
    expect(workflow, isNot(contains('secrets.')));
    expect(workflow, isNot(contains('pull_request_target')));
  });

  test('full validation never skips by event or path', () {
    final workflow = read('ci.yml');
    checkFullValidation(workflow);
    for (final text in ['pull_request', 'merge_group', 'github.event.']) {
      expect(workflow, isNot(contains(text)));
    }
    expect(
      workflow,
      contains("steps.check-sonar-token.outputs.token_available == 'true'"),
    );
  });

  test('schedule and release run full validation', () {
    checkScheduledValidation(read('scheduled-validation.yml'));
    checkReleaseValidation(read('release.yml'));
  });

  test('broken schedule and release validation contracts are rejected', () {
    final schedule = read('scheduled-validation.yml');
    for (final broken in [
      schedule.replaceFirst(
        'uses: ./.github/workflows/ci.yml',
        'uses: ./other.yml',
      ),
      schedule.replaceFirst(
        r'if [ "$GITHUB_EVENT_NAME" = schedule ] && '
            r'[ "$last_green" = "$GITHUB_SHA" ]; then',
        'if true; then',
      ),
    ]) {
      expect(
        () => checkScheduledValidation(broken),
        throwsA(isA<TestFailure>()),
      );
    }

    final release = read('release.yml');
    for (final broken in [
      release.replaceFirst('needs: full-validation', 'needs: []'),
      release.replaceFirst(
        "if: contains(github.event.head_commit.message, 'chore(release)')",
        'if: always() && contains(github.event.head_commit.message, '
            "'chore(release)')",
        release.indexOf('\n  release:'),
      ),
      release.replaceFirst(
        'uses: ./.github/workflows/ci.yml',
        'uses: ./other.yml',
      ),
    ]) {
      expect(() => checkReleaseValidation(broken), throwsA(isA<TestFailure>()));
    }

    final full = read('ci.yml');
    expect(
      () => checkFullValidation(
        full.replaceFirst(
          'run: exit 1',
          'run: exit 0',
          full.indexOf('\n  full-validation-success:'),
        ),
      ),
      throwsA(isA<TestFailure>()),
    );
  });

  test('lockfile repair dispatches the required check', () {
    expect(
      read('lockfiles.yml'),
      contains('gh workflow run .github/workflows/pr.yml'),
    );
    expect(read('pr.yml'), contains('\n  workflow_dispatch:\n'));
  });

  test('a gate missing a job or failure check is rejected', () {
    final workflow = read('pr.yml');
    final gate = jobs(workflow)['ci-success']!;
    final brokenNeeds = workflow.replaceFirst(
      gate,
      gate.replaceFirst(
        RegExp(r'^    needs:.*$', multiLine: true),
        '    needs: []',
      ),
    );
    expect(
      () => checkGate(brokenNeeds, 'ci-success'),
      throwsA(isA<TestFailure>()),
    );
    final brokenFailure = workflow.replaceFirst(
      "contains(needs.*.result, 'failure')",
      'false',
    );
    expect(
      () => checkGate(brokenFailure, 'ci-success'),
      throwsA(isA<TestFailure>()),
    );
  });
}
