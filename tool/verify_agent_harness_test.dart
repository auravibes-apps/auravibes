import 'dart:convert';
import 'dart:io';

import 'verify_agent_harness.dart' as harness;

void expect(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  expect(
    harness.inside(r'C:\repo\docs\guide.md', r'C:\repo', r'\'),
    'Windows descendant must be inside the repository',
  );
  expect(
    !harness.inside(r'C:\repo-other\guide.md', r'C:\repo', r'\'),
    'Windows sibling must remain outside the repository',
  );
  expect(harness.inside(r'C:\repo', r'C:\repo', r'\'), 'Windows root');
  expect(harness.inside(r'C:\guide.md', r'C:\', r'\'), 'Windows drive child');
  expect(harness.inside('/repo/docs/guide.md', '/repo', '/'), 'POSIX child');
  expect(
    !harness.inside('/repo-other/guide.md', '/repo', '/'),
    'POSIX sibling',
  );
  expect(harness.inside('/guide.md', '/', '/'), 'Filesystem root child');
  final temp = Directory.systemTemp.createTempSync('harness-test-');
  final root = temp.path;
  void write(String path, String text) {
    final file = File('$root/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }

  void alias(String path) =>
      Link('$root/$path/CLAUDE.md').createSync('AGENTS.md');
  void clean() =>
      expect(harness.verify(root).isEmpty, harness.verify(root).join('\n'));
  void reports(String message) {
    final errors = harness.verify(root);
    expect(
      errors.any((error) => error.contains(message)),
      'Expected $message: $errors',
    );
  }

  void links(String input, List<String> expected) {
    final actual = harness.markdownLinks(input).toList();
    expect(
      jsonEncode(actual) == jsonEncode(expected),
      'Expected $expected, got $actual',
    );
  }

  try {
    write('AGENTS.md', '# Instructions\n[Scope](app/AGENTS.md)\n');
    write('app/AGENTS.md', '# Instructions\n');
    Link('$root/CLAUDE.md').createSync('AGENTS.md');
    alias('app');
    write('docs/ARCHITECTURE.md', '# Architecture\n');
    write('docs/agents/commands.md', '# Commands\n');
    write(
      'pubspec.yaml',
      'name: test\nmelos:\n  scripts:\n    validate:quick:\n'
          '      run: echo test\n',
    );
    write('CONTEXT-MAP.md', '[Context](app/CONTEXT.md)\n');
    write('app/CONTEXT.md', '# Context\n\nOwns workspace state.\n');
    write('README.md', '# Readme\n');
    write('CONTRIBUTING.md', '# Contributing\n');
    write(
      '.agents/skills/example/SKILL.md',
      '---\nname: example\ndescription: Example task.\n---\n',
    );
    clean();
    write('AGENTS.md', '[Nested scope](app/nested/AGENTS.md)\n');
    write('app/nested/AGENTS.md', '# Nested instructions\n');
    write('CONTEXT-MAP.md', '[Nested context](app/nested/CONTEXT.md)\n');
    write('app/nested/CONTEXT.md', '# Context\n\nPlaceholder.\n');
    reports('Expected symlink');
    reports('Placeholder context document');
    alias('app/nested');
    write('app/nested/CONTEXT.md', '# Context\n\nOwns nested state.\n');
    clean();
    write('AGENTS.md', '# Instructions\n[Scope](app/AGENTS.md)\n');
    write('CONTEXT-MAP.md', '[Context](app/CONTEXT.md)\n');
    write(
      '.agents/skills/example/SKILL.md',
      '---\nname: example\ndescription: Example.\n---\n[steps](references/steps.md)\n',
    );
    write(
      '.agents/skills/example/references/steps.md',
      '[details](missing.md)\n',
    );
    reports('references/steps.md: Dead reference: missing.md');
    write('.agents/skills/example/references/steps.md', '# Steps\n');
    clean();
    for (final path in [
      'AGENTS.md',
      'app/AGENTS.md',
      'docs/agents/commands.md',
      '.agents/skills/example/SKILL.md',
    ]) {
      final file = File('$root/$path');
      final original = file.readAsStringSync();
      file.writeAsStringSync('$original\nmelos run missing:script\n');
      reports(
        '$path: line ${const LineSplitter().convert(original).length + 2}: '
        "Unknown Melos script 'missing:script'",
      );
      file.writeAsStringSync(original);
    }
    final standalone = File('$root/tool/verify_agent_harness.dart');
    standalone.parent.createSync();
    File(
      File.fromUri(Platform.script).parent.uri
          .resolve('verify_agent_harness.dart')
          .toFilePath(),
    ).copySync(standalone.path);
    final packages = File.fromUri(Platform.script).parent.uri
        .resolve('harness/.dart_tool/package_config.json')
        .toFilePath();
    var command = Process.runSync(Platform.resolvedExecutable, [
      '--packages=$packages',
      standalone.path,
    ], workingDirectory: root);
    expect(
      command.exitCode == 0 &&
          (command.stdout as String).contains('Harness verification passed'),
      'Standalone success failed: ${command.stderr}',
    );
    write('README.md', '[broken](missing.md)\n');
    command = Process.runSync(Platform.resolvedExecutable, [
      '--packages=$packages',
      standalone.path,
    ], workingDirectory: root);
    expect(
      command.exitCode == 1 &&
          (command.stderr as String).contains('Dead reference: missing.md'),
      'Standalone failure was not reported: ${command.stderr}',
    );
    write('README.md', '# Readme\n');
    write(
      'AGENTS.md',
      '# Instructions\n[Scope](app/AGENTS.md)\n[New](new/AGENTS.md)\n',
    );
    write('new/AGENTS.md', '# New\n');
    reports('new/CLAUDE.md: Expected symlink');
    alias('new');
    clean();
    write('docs/agents/commands.md', 'melos run validate:quik\n');
    reports("line 1: Unknown Melos script 'validate:quik'");
    write(
      'docs/agents/commands.md',
      '```yaml\nrun: melos run fictional\n```\nmelos run validate:quick\n',
    );
    clean();
    write('.github/workflows/check.yml', '- uses: example/action@v4\n');
    reports('example/action@v4');
    write(
      '.github/actions/example/action.yml',
      'runs:\n  steps:\n    - uses: example/composite@main\n',
    );
    reports('example/composite@main');
    File('$root/.github/actions/example/action.yml').deleteSync();
    write(
      '.github/workflows/check.yml',
      '- uses: example/action@0123456789abcdef0123456789abcdef01234567\n- uses: ./local\n- uses: \$/local\n',
    );
    clean();
    write('app/CONTEXT.md', '# Context\n\nPlaceholder.\n');
    reports('app/CONTEXT.md: Placeholder');
    write('app/CONTEXT.md', '# Context\n\n- TODO: add terms\n');
    reports('app/CONTEXT.md: Empty');
    write('app/CONTEXT.md', '# Context\n\nOwns state. [detail](missing.md)\n');
    reports('app/CONTEXT.md: Dead reference: missing.md');
    write('app/CONTEXT.md', '# Context\n\nOwns state.\n');
    File('$root/app/CONTEXT.md').deleteSync();
    reports('app/CONTEXT.md: Missing context document');
    write('app/CONTEXT.md', '# Context\n\nOwns state.\n');
    File('$root/CONTEXT-MAP.md').deleteSync();
    reports('CONTEXT-MAP.md: Missing');
    write('CONTEXT-MAP.md', '# Empty\n');
    reports('CONTEXT-MAP.md: No local context');
    write('CONTEXT-MAP.md', '[Context](app/CONTEXT.md)\n');
    links(
      '[one](a.md) [two](b.md#heading)\n`[sample](missing.md)`\n'
      '```md\n[example](missing.md)\n```\n[space](<a file.md>)\n',
      ['a.md', 'b.md#heading', 'a file.md'],
    );
    links(
      '[guide][guide]\n[guide]: docs/guide.md#start\n<img src="images/diagram.svg">\n',
      ['docs/guide.md#start', 'images/diagram.svg'],
    );
    links(
      '[guide][guide]\n![logo][logo]\n[guide]: docs/guide.md#start\n[logo]: <images/logo mark.svg> "Logo"\n<img alt="diagram" src="images/diagram.svg">\n`<img src="inline-code.png">`\n<!-- [hidden](comment.md) <img src="comment.png"> -->\n```html\n<img src="fenced-code.png">\n```\n',
      ['docs/guide.md#start', 'images/logo mark.svg', 'images/diagram.svg'],
    );
    links('- Parent\n    - [guide](missing-guide.md)\n', ['missing-guide.md']);
    links(
      '    [indented](missing.md)\n- Parent\n    - Child\n        ```md\n'
      '        [nested](missing.md)\n        ```\n',
      [],
    );
    links('[guide][guide]\n\n[guide]:\n  docs/guide.md\n', ['docs/guide.md']);
    links('[${r'\' * 64}]missing-colon', []);
    links(
      '<p>\n    <img\n        alt="diagram"\n        src="missing-html.png"\n    >\n</p>\n',
      ['missing-html.png'],
    );
    links(
      '<select><img src="one&amp;two.png" src="&#46;&#46;/missing.png"></select>',
      ['one&two.png', '../missing.png'],
    );
    links('<img src="a>b.png">\n<script><img src="ignored.png"></script>', [
      'a>b.png',
    ]);
    links('The example is `<div>`.\n```md\n[example](missing.md)\n```\n', []);
    links('<details>\n\n```md\n[example](missing.md)\n```\n</details>\n', []);
    write(
      'README.md',
      '[![badge](https://example.com/badge.svg)](missing-page.md)\n',
    );
    reports('README.md: Dead reference: missing-page.md');
    write('docs/guide(v2).md', '# Guide\n');
    write('docs/space guide.md', '# Guide\n');
    write(
      'README.md',
      '[plain](docs/guide\\(v2\\).md)\n[angle](<docs/guide\\(v2\\).md>)\n[guide]: docs/guide\\(v2\\).md\n[encoded](docs/space%20guide.md)\n',
    );
    clean();
    write('README.md', '[external](https://example.com)\n[section](#here)\n');
    clean();
    write(
      'README.md',
      '[setup](docs/missing-setup.md)\n![diagram](assets/missing.png)\n[missing guide][guide]\n[guide]: docs/missing-reference.md\n<img alt="diagram" src="assets/missing-html.png">\n',
    );
    write('CONTRIBUTING.md', '[agent guide](docs/agents/missing-guide.md)\n');
    write('docs/agents/commands.md', '[missing](../missing-domain.md)\n');
    write(
      '.agents/plugins/example/README.md',
      '[missing](missing-plugin-doc.md)\n',
    );
    for (final target in [
      'docs/missing-setup.md',
      'assets/missing.png',
      'docs/missing-reference.md',
      'assets/missing-html.png',
      'docs/agents/missing-guide.md',
      '../missing-domain.md',
      'missing-plugin-doc.md',
    ]) {
      reports('Dead reference: $target');
    }
    write('README.md', '# Readme\n');
    write('CONTRIBUTING.md', '# Contributing\n');
    write('docs/agents/commands.md', '# Commands\n');
    Directory('$root/.agents/plugins').deleteSync(recursive: true);
    Link('$root/docs/outside').createSync(temp.parent.path);
    write('README.md', '[outside](docs/outside/missing.md)\n');
    reports('escapes repository');
    Link('$root/docs/outside').deleteSync();
    write('README.md', '# Readme\n');
    Link('$root/CLAUDE.md').deleteSync();
    write('CLAUDE.md', 'duplicate');
    write('.agents/skills/example/SKILL.md', '---\nname: wrong\n---\n');
    reports('Expected symlink');
    reports('Missing description');
    reports('differs from directory');
    File('$root/CLAUDE.md').deleteSync();
    Link('$root/CLAUDE.md').createSync('AGENTS.md');
    write(
      '.agents/skills/example/SKILL.md',
      '---\nname: example\ndescription: Example.\n---\n',
    );
    write(
      '.agents/skills/${'b' * 64}/SKILL.md',
      '---\nname: ${'b' * 64}\ndescription: ${'x' * 1024}\n---\n',
    );
    write(
      '.agents/skills/folded/SKILL.md',
      '---\nname: folded\ndescription: >-\n'
          "  ${'x' * 512}\n  ${'y' * 511}\n---\n",
    );
    clean();
    write(
      '.agents/skills/Bad_name/SKILL.md',
      '---\nname: Bad_name\ndescription: valid\n---\n',
    );
    reports('Skill name must use lowercase letters');
    Directory('$root/.agents/skills/Bad_name').deleteSync(recursive: true);
    for (final name in [
      'Uppercase',
      'two words',
      '_underscore',
      '-leading',
      'trailing-',
      'two--hyphens',
    ]) {
      write(
        '.agents/skills/$name/SKILL.md',
        '---\nname: $name\ndescription: valid\n---\n',
      );
      reports(
        '.agents/skills/$name/SKILL.md: Skill name must use lowercase letters',
      );
      Directory('$root/.agents/skills/$name').deleteSync(recursive: true);
    }
    write(
      '.agents/skills/${'a' * 65}/SKILL.md',
      '---\nname: ${'a' * 65}\ndescription: valid\n---\n',
    );
    reports('Skill name must contain 1 to 64 characters (got 65)');
    Directory('$root/.agents/skills/${'a' * 65}').deleteSync(recursive: true);
    write(
      '.agents/skills/long/SKILL.md',
      '---\nname: long\ndescription: |-\n  ${'x' * 1025}\n---\n',
    );
    reports('Skill description must be at most 1024 characters (got 1025)');
    Directory('$root/.agents/skills/long').deleteSync(recursive: true);
    write(
      '.agents/skills/empty/SKILL.md',
      '---\nname: empty\ndescription: >-\n---\n',
    );
    reports('.agents/skills/empty/SKILL.md: Missing description');
    Directory('$root/.agents/skills/empty').deleteSync(recursive: true);
    final scenario = {
      'id': 1,
      'prompt': 'task',
      'expected_output': 'result',
      'files': <String>[],
    };
    write(
      '.agents/skills/example/evals/evals.json',
      jsonEncode({
        'skill_name': 'example',
        'evals': [scenario, scenario],
      }),
    );
    reports('unique integers');
    write('.agents/skills/example/evals/evals.json', '{bad');
    reports('Invalid evaluation cases');
    write(
      '.agents/skills/example/SKILL.md',
      '---\nname: example\ndescription: Example.\n---\n[escape](../../../../outside.md)\n',
    );
    reports('escapes repository');
    stdout.writeln('Harness verification regression scenarios passed.');
  } finally {
    temp.deleteSync(recursive: true);
  }
}
