import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'classify_ci_changes.dart';

void main() {
  test('routes representative inputs and preserves mixed changes', () {
    final cases = <String, Map<String, bool>>{
      'README.md': {'run_code_checks': false, 'run_server_integration': false},
      '.agents/skills/example/evals/evals.json': {'run_code_checks': false},
      '.agents/skills/example/scripts/validate.py': {'run_code_checks': true},
      'docs/audits/example/screenshot.json': {'run_code_checks': false},
      'docs/audits/example/assets/config.json': {'run_code_checks': true},
      'renovate.json': {
        'run_code_checks': false,
        'renovate_config_changes': true,
      },
      'apps/auravibes_app/lib/main.dart': {
        'run_code_checks': true,
        'run_ui_goldens': true,
        'run_server_integration': false,
      },
      'apps/auravibes_app/lib/features/profile/profile_model.dart': {
        'run_ui_goldens': false,
      },
      'apps/auravibes_app/lib/features/profile/screens/profile_screen.dart': {
        'run_ui_goldens': true,
      },
      'apps/auravibes_app/test/widgets/goldens/shell.png': {
        'run_ui_goldens': true,
        'run_code_checks': false,
      },
      'packages/auravibes_ui/lib/button.dart': {'run_ui_goldens': true},
      'packages/auravibes_engine/lib/engine.dart': {
        'run_server_integration': true,
      },
      'apps/auravibes_server/README.md': {'run_server_integration': false},
      'apps/auravibes_server/lib/src/endpoints/chat.dart': {
        'run_server_integration': true,
        'run_generated_checks': true,
      },
      'packages/core/pubspec.lock': {
        'run_dependency_preflight': true,
        'run_generated_checks': true,
      },
      '.fvmrc': {
        'run_dependency_preflight': true,
        'run_server_integration': true,
      },
      '.github/actions/setup-workspace/action.yml': {
        'run_dependency_preflight': true,
      },
      '.github/workflows/ci.yml': {
        'run_code_checks': false,
        'run_ci_tool_checks': true,
      },
      'tool/classify_ci_changes.dart': {
        'run_code_checks': false,
        'run_ci_tool_checks': true,
      },
      'tool/classify_ci_changes_test.dart': {
        'run_code_checks': false,
        'run_ci_tool_checks': true,
      },
      for (final path in [
        'tool/ci_summary.dart',
        'tool/ci_summary_test.dart',
        'tool/verify_agent_harness.dart',
        'tool/verify_agent_harness_test.dart',
      ])
        path: {'run_code_checks': false, 'run_ci_tool_checks': true},
      'tool/changed_test_selector.dart': {
        'run_ci_tool_checks': true,
        'run_ci_selector_checks': true,
      },
      'tool/sync_object_gateway_schema.dart': {
        'run_code_checks': true,
        'run_generated_checks': true,
      },
      'services/object_gateway/server.dart': {
        'run_code_checks': false,
        'run_server_integration': false,
      },
      'Dockerfile': {'run_code_checks': false, 'run_server_integration': true},
      'apps/auravibes_app/android/app/build.gradle': {'run_code_checks': false},
    };
    for (final entry in cases.entries) {
      final result = classifyPaths([entry.key]);
      for (final expected in entry.value.entries) {
        expect(
          result[expected.key],
          expected.value,
          reason: '${entry.key}: ${expected.key}',
        );
      }
    }
    final mixed = classifyPaths([
      'renovate.json',
      r'apps\auravibes_app\lib\main.dart',
    ]);
    expect(mixed['renovate_config_changes'], isTrue);
    expect(mixed['run_code_checks'], isTrue);
    expect(mixed['run_ui_goldens'], isTrue);
    expect(
      classifyPaths(
        ['packages/core/lib/core.dart'],
        generatedSourcePaths: ['packages/core/lib/core.dart'],
      )['run_generated_checks'],
      isTrue,
    );
  });

  test('CLI detects generated sources in either revision and ignores invalid revisions', () {
    final dir = Directory.systemTemp.createTempSync('classify_ci_');
    addTearDown(() => dir.deleteSync(recursive: true));
    void git(List<String> args) {
      final result = Process.runSync('git', args, workingDirectory: dir.path);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }

    git(['init', '-q']);
    git(['config', 'user.email', 'test@example.com']);
    git(['config', 'user.name', 'Test']);
    File('${dir.path}/model.dart').writeAsStringSync("part 'model.g.dart';\n");
    git(['add', 'model.dart']);
    git(['commit', '-qm', 'generated']);
    File('${dir.path}/model.dart').writeAsStringSync('class Model {}\n');
    git(['commit', '-qam', 'plain']);
    final script = '${dir.path}/classify_ci_changes.dart';
    File('tool/classify_ci_changes.dart').copySync(script);
    ProcessResult run(List<String> args) => Process.runSync(
      Platform.resolvedExecutable,
      [script, ...args],
      workingDirectory: dir.path,
    );
    // The classifier reads paths on stdin, so use a shell-free process below.
    final command = Process.runSync('sh', [
      '-c',
      'printf "model.dart\\n" | "\$1" "\$2" --base "\$3" --head "\$4"',
      'sh',
      Platform.resolvedExecutable,
      script,
      'HEAD^',
      'HEAD',
    ], workingDirectory: dir.path);
    expect(command.exitCode, 0, reason: '${command.stderr}');
    expect(
      (jsonDecode(command.stdout as String) as Map)['run_generated_checks'],
      isTrue,
    );
    final invalid = Process.runSync('sh', [
      '-c',
      'printf "model.dart\\n" | "\$1" "\$2" --base missing --head missing',
      'sh',
      Platform.resolvedExecutable,
      script,
    ], workingDirectory: dir.path);
    expect(invalid.exitCode, 0, reason: '${invalid.stderr}');
    expect(
      (jsonDecode(invalid.stdout as String) as Map)['run_generated_checks'],
      isFalse,
    );
    expect(run(['--base', 'HEAD']).exitCode, 2);
  });
}
