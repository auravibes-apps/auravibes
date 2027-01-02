import 'dart:convert';
import 'dart:io';

const selectorPaths = {
  'tool/changed_test_selector.dart',
  'tool/changed_test_selector_test.dart',
};
const Set<String> routingPaths = {
  ...selectorPaths,
  '.github/workflows/ci.yml',
  'tool/classify_ci_changes.dart',
  'tool/classify_ci_changes_test.dart',
  'tool/ci_summary.dart',
  'tool/ci_summary_test.dart',
  'tool/ci_workflows_test.dart',
  'tool/sync_object_gateway_schema_test.dart',
  'tool/verify_agent_harness.dart',
  'tool/verify_agent_harness_test.dart',
};
const documentationFiles = {'readme', 'changelog', 'license'};
const assetSuffixes = [
  '.aac',
  '.avif',
  '.bmp',
  '.gif',
  '.ico',
  '.jpeg',
  '.jpg',
  '.mp3',
  '.mp4',
  '.ogg',
  '.otf',
  '.png',
  '.svg',
  '.ttf',
  '.wav',
  '.webm',
  '.webp',
  '.woff',
  '.woff2',
];
const platforms = {'android', 'ios', 'linux', 'macos', 'web', 'windows'};
const sharedPaths = {
  '.fvmrc',
  '.vscode/settings.json',
  'melos.yaml',
  'pubspec.yaml',
  'pubspec.lock',
  'pubspec_overrides.yaml',
};
const generatedConfigs = {
  'build.yaml',
  '.fvmrc',
  'pubspec.yaml',
  'pubspec.lock',
  'pubspec_overrides.yaml',
};
const generatedSources = {
  'tool/run_quiet.dart',
  'tool/sync_object_gateway_schema.dart',
  'apps/auravibes_server/test/integration/test_tools/serverpod_test_tools.dart',
};
const goldenSegments = {
  'components',
  'dialogs',
  'pages',
  'presentation',
  'providers',
  'router',
  'screens',
  'shell',
  'styles',
  'theme',
  'themes',
  'views',
  'widgets',
};
const goldenTests = {
  'apps/auravibes_app/test/features/markdown/screens/markdown_editor_screen_test.dart',
  'apps/auravibes_app/test/features/service_connections/screens/service_connection_edit_screen_test.dart',
  'apps/auravibes_app/test/features/service_connections/screens/service_connections_screen_test.dart',
  'apps/auravibes_app/test/features/tools/widgets/tools_workspace_list_test.dart',
  'apps/auravibes_app/test/features/workspaces/screens/workspace_management_screen_test.dart',
  'apps/auravibes_app/test/widgets/responsive_shell_layout_test.dart',
  'apps/auravibes_app/test/widgets/responsive_shell_test.dart',
  'packages/auravibes_ui/test/src/organisms/auravibes_input_test.dart',
};

bool endsWithAny(String value, Iterable<String> suffixes) =>
    suffixes.any(value.endsWith);
bool startsWithAny(String value, Iterable<String> prefixes) =>
    prefixes.any(value.startsWith);
String filename(String path) => path.split('/').last.toLowerCase();
bool isDocs(String path) =>
    endsWithAny(filename(path), ['.md', '.mdx']) ||
    documentationFiles.contains(filename(path));
bool skillMetadata(String path) =>
    path.startsWith('.agents/skills/') &&
    (endsWithAny(filename(path), ['.md', '.mdx']) ||
        path.endsWith('/evals/evals.json'));
bool objectGateway(String path) =>
    path == '.github/workflows/object-gateway.yml' ||
    path.startsWith('services/object_gateway/');
bool staticAsset(String path) => endsWithAny(path.toLowerCase(), assetSuffixes);
bool docsMedia(String path) =>
    staticAsset(path) && startsWithAny(path, ['doc/', 'docs/']);
bool goldenMedia(String path) {
  final parts = path.split('/');
  return staticAsset(path) &&
      startsWithAny(path, [
        'apps/auravibes_app/test/',
        'packages/auravibes_ui/test/',
      ]) &&
      (parts.contains('goldens') ||
          parts.last.toLowerCase().contains('golden'));
}

bool dockerPath(String path) {
  final name = path.split('/').last;
  return name == '.dockerignore' ||
      name.startsWith('Dockerfile') ||
      name.endsWith('.Dockerfile') ||
      (endsWithAny(name, ['.yml', '.yaml']) &&
          startsWithAny(name, ['compose', 'docker-compose'])) ||
      {
        'scripts/start_server.sh',
        'scripts/stop_server.sh',
        'scripts/serverpod_worktree_env.sh',
      }.contains(path);
}

bool routedInput(String path) {
  final parts = path.split('/');
  return (parts.length > 2 &&
          parts[0] == 'apps' &&
          parts[1] == 'auravibes_app' &&
          platforms.contains(parts[2])) ||
      (staticAsset(path) &&
          startsWithAny(path, [
            'apps/auravibes_app/assets/',
            'packages/auravibes_ui/assets/',
          ])) ||
      goldenMedia(path);
}

bool codeChecks(String path) {
  final name = filename(path);
  if (routingPaths.contains(path) ||
      objectGateway(path) ||
      skillMetadata(path) ||
      (path.startsWith('docs/audits/') &&
          !path.contains('/assets/') &&
          !path.contains('/generated/') &&
          name.endsWith('.json')) ||
      path == 'renovate.json' ||
      docsMedia(path) ||
      routedInput(path) ||
      dockerPath(path)) {
    return false;
  }
  if (startsWithAny(path, ['.github/', '.fvm/', 'assets/']) ||
      {'.fvmrc', '.vscode/settings.json'}.contains(path) ||
      path.contains('/assets/')) {
    return true;
  }
  return !(isDocs(path) ||
      path.startsWith('.pi/') ||
      path == 'sonar-project.properties');
}

bool serverIntegration(String path) {
  if (routingPaths.contains(path) ||
      objectGateway(path) ||
      isDocs(path) ||
      skillMetadata(path) ||
      docsMedia(path)) {
    return false;
  }
  return dockerPath(path) ||
      startsWithAny(path, [
        'apps/auravibes_server/',
        'packages/auravibes_engine/',
        '.github/',
        '.fvm/',
      ]) ||
      sharedPaths.contains(path);
}

bool uiGoldens(String path) {
  if (startsWithAny(path, [
        'apps/auravibes_app/assets/',
        'packages/auravibes_ui/lib/',
        'packages/auravibes_ui/assets/',
      ]) ||
      goldenTests.contains(path) ||
      goldenMedia(path)) {
    return true;
  }
  final parts = path.split('/');
  if (startsWithAny(path, [
    'apps/auravibes_app/test/',
    'packages/auravibes_ui/test/',
  ])) {
    return parts.last.toLowerCase().contains('golden') ||
        parts.contains('goldens');
  }
  if (!path.startsWith('apps/auravibes_app/lib/')) return false;
  return {
        'apps/auravibes_app/lib/main.dart',
        'apps/auravibes_app/lib/main_device_preview.dart',
      }.contains(path) ||
      parts.skip(3).take(parts.length - 4).any(goldenSegments.contains);
}

bool generatedChecks(String path) =>
    generatedSources.contains(path) ||
    generatedConfigs.contains(filename(path)) ||
    endsWithAny(filename(path), ['.g.dart', '.freezed.dart', '.mocks.dart']) ||
    path.endsWith('.spy.yaml') ||
    path == 'melos.yaml' ||
    path == 'apps/auravibes_server/config/generator.yaml' ||
    startsWithAny(path, [
      'apps/auravibes_server/lib/',
      'packages/auravibes_server_client/lib/src/protocol/',
    ]);
bool dependencyPreflight(String path) =>
    {
      '.fvmrc',
      '.github/actions/setup-workspace/action.yml',
      'melos.yaml',
    }.contains(path) ||
    {
      'pubspec.yaml',
      'pubspec.lock',
      'pubspec_overrides.yaml',
    }.contains(filename(path));

Map<String, bool> classifyPaths(
  Iterable<String> paths, {
  Iterable<String> generatedSourcePaths = const [],
}) {
  final normalized = paths
      .where((p) => p.isNotEmpty)
      .map((p) => p.replaceAll(r'\', '/'))
      .toList();
  final sources = generatedSourcePaths
      .map((p) => p.replaceAll(r'\', '/'))
      .toSet();
  return {
    'renovate_config_changes': normalized.contains('renovate.json'),
    'run_ci_selector_checks': normalized.any(selectorPaths.contains),
    'run_ci_tool_checks': normalized.any(routingPaths.contains),
    'run_code_checks': normalized.any(codeChecks),
    'run_dependency_preflight': normalized.any(dependencyPreflight),
    'run_generated_checks': normalized.any(
      (p) => generatedChecks(p) || sources.contains(p),
    ),
    'run_server_integration': normalized.any(serverIntegration),
    'run_ui_goldens': normalized.any(uiGoldens),
  };
}

void main(List<String> args) {
  String? base;
  String? head;
  for (var i = 0; i < args.length; i++) {
    if ((args[i] != '--base' && args[i] != '--head') || i + 1 == args.length) {
      stderr.writeln(
        'Usage: dart tool/classify_ci_changes.dart [--base REV --head REV]',
      );
      exitCode = 2;
      return;
    }
    if (args[i] == '--base') {
      base = args[++i];
    } else {
      head = args[++i];
    }
  }
  if ((base == null) != (head == null)) {
    stderr.writeln('--base and --head must be provided together');
    exitCode = 2;
    return;
  }
  final paths = <String>[];
  String? line;
  while ((line = stdin.readLineSync()) != null) {
    if (line!.isNotEmpty) paths.add(line);
  }
  final sources = <String>{};
  if (base != null && head != null) {
    final part = RegExp(
      r'''^\s*part\s+['"][^'"]+\.(?:g|freezed|mocks)\.dart['"]''',
      multiLine: true,
    );
    for (final path
        in paths
            .map((p) => p.replaceAll(r'\', '/'))
            .where((p) => p.endsWith('.dart'))) {
      for (final revision in [base, head]) {
        final result = Process.runSync('git', ['show', '$revision:$path']);
        if (result.exitCode == 0 && part.hasMatch(result.stdout as String)) {
          sources.add(path);
          break;
        }
      }
    }
  }
  stdout.writeln(
    jsonEncode(classifyPaths(paths, generatedSourcePaths: sources)),
  );
}
