import 'dart:convert';
import 'dart:io';

final Map<String, String> env = Platform.environment;
String requiredEnv(String key) {
  final value = env[key];
  if (value == null || value.isEmpty) throw StateError('Missing $key');
  return value;
}

String command(String executable, List<String> arguments) {
  final result = Process.runSync(executable, arguments);
  if (result.exitCode != 0) {
    throw StateError('$executable failed: ${result.stderr}');
  }
  return result.stdout as String;
}

String hash(File file) =>
    command('shasum', ['-a', '256', file.path]).split(RegExp(r'\s+')).first;
String host() => command('uname', ['-srm']).trim();
String name(File file) => file.uri.pathSegments.last;
File sidecar(File png) =>
    File('${png.path.substring(0, png.path.length - 4)}.json');
Map<String, dynamic> metadata(File file) =>
    jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
void writeJson(File file, Object value) => file.writeAsStringSync(
  '${const JsonEncoder.withIndent('  ').convert(value)}\n',
);
void removeManifest(Directory root) {
  final file = File('${root.path}/capture-manifest.json');
  if (file.existsSync()) file.deleteSync();
}

List<File> images(Directory directory) {
  if (!directory.existsSync()) return [];
  return directory
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.png'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

void firstChat(Directory root) {
  removeManifest(root);
  final expected = {
    ('before-raw', 'IntroRoute-duo_closed-light.png'): 'before-first-chat',
    ('after-raw', 'IntroRoute-duo_closed-light.png'): 'after-first-chat',
    ('before-raw', 'Intro-Chooser-en-mobile.png'): 'before-setup-choice',
    ('after-raw', 'Intro-Chooser-en-mobile.png'): 'after-setup-choice',
    ('before-raw', 'ConversationRoute-duo_closed-light.png'):
        'before-empty-conversation',
    ('after-raw', 'ConversationRoute-duo_closed-light.png'):
        'after-empty-conversation',
  };
  final captures = <Object>[];
  for (final entry in expected.entries) {
    final (directory, suffix) = entry.key;
    final matches = images(Directory('${root.path}/$directory'))
        .where((file) => name(file).endsWith(suffix))
        .toList();
    if (matches.length != 1) {
      throw StateError(
        'Expected one $directory/*$suffix; found ${matches.length}',
      );
    }
    final png = matches.single;
    final json = sidecar(png);
    if (!json.existsSync()) {
      throw StateError('Missing capture sidecar: ${json.path}');
    }
    final data = metadata(json);
    final source = requiredEnv(
      directory == 'before-raw'
          ? 'FIRST_CHAT_BASELINE_SHA'
          : 'FIRST_CHAT_FEATURE_SHA',
    );
    final captureName = data['name'] as String? ?? '';
    final route = data['route'] as String? ?? '';
    final conversation = captureName.contains('ConversationRoute-');
    final guide = captureName.startsWith('IntroRoute-');
    final viewport = data['viewport'];
    bool dimensions(num width, num height) =>
        viewport is List &&
        viewport.length == 2 &&
        viewport[0] == width &&
        viewport[1] == height;
    final families = (data['fonts'] as List? ?? [])
        .map((font) => (font as Map)['family'])
        .toSet();
    if (captureName.isEmpty ||
        data['sourceFingerprint'] != source ||
        (conversation
            ? !route.startsWith('/workspaces/') || !route.contains('/chats/')
            : route != '/intro') ||
        (conversation && !dimensions(466, 678)) ||
        (guide && (!dimensions(466, 678) || data['textScale'] != 1)) ||
        (!guide &&
            !conversation &&
            (!dimensions(360, 640) || data['textScale'] != 1.8)) ||
        data['locale'] != 'en' ||
        data['renderer'] != 'Flutter widget-test Skia, linux' ||
        !families.containsAll({'Inter', 'Roboto', 'MaterialIcons'}) ||
        families.contains('Ahem')) {
      throw StateError('Invalid capture metadata: ${json.path}');
    }
    data['fixture'] = conversation
        ? 'Persisted local workspace with one empty conversation, no messages, '
              'and an empty composer; no models or cloud accounts'
        : 'Empty in-memory database; no workspace or account; first-run intro '
              'guide and advanced setup before workspace creation';
    writeJson(json, data);
    png.copySync('${root.path}/${entry.value}.png');
    json.copySync('${root.path}/${entry.value}.json');
    captures.add({
      'image': '${entry.value}.png',
      'sidecar': '${entry.value}.json',
      'captureName': data['name'],
      'sourceFingerprint': source,
    });
  }
  writeJson(File('${root.path}/capture-manifest.json'), {
    'baselineSha': requiredEnv('FIRST_CHAT_BASELINE_SHA'),
    'featureSha': requiredEnv('FIRST_CHAT_FEATURE_SHA'),
    'captures': captures,
  });
}

void lintPaths(File generated, String baseline) {
  Set<String> paths(String output) =>
      output.split('\x00').where((path) => path.isNotEmpty).toSet();
  final allowed = paths(
    command('git', ['diff', '--name-only', '-z', baseline, 'HEAD']),
  )..addAll(paths(generated.readAsStringSync()));
  final unexpected = paths(
    command('git', ['diff', '--name-only', '-z']),
  ).difference(allowed).toList()..sort();
  if (unexpected.isNotEmpty) {
    throw StateError(
      'Lint fix touched unrelated paths: ${unexpected.join(', ')}',
    );
  }
}

void manifest(Directory root, {required bool labels}) {
  root.createSync(recursive: true);
  removeManifest(root);
  final baselineFile = File('${root.path}/baseline-sha.txt');
  final baseline = labels
      ? (baselineFile.existsSync()
            ? baselineFile.readAsStringSync().trim()
            : null)
      : requiredEnv('VERIFICATION_BASELINE_SHA');
  final feature = requiredEnv(
    labels ? 'GITHUB_SHA' : 'VERIFICATION_FEATURE_SHA',
  );
  final captures = <Object>[];
  final counts = <String, int>{};
  for (final phase in ['before', 'after']) {
    final revision = phase == 'before' ? baseline : feature;
    final files = images(Directory('${root.path}/$phase'));
    counts[phase] = files.length;
    for (final png in files) {
      final json = sidecar(png);
      if (!json.existsSync()) {
        throw StateError('Capture has no JSON provenance: ${name(png)}');
      }
      final data = metadata(json);
      if (revision == null ||
          revision.isEmpty ||
          data['sourceFingerprint'] != revision ||
          (labels && data['stage'] != phase)) {
        throw StateError('Capture provenance mismatch: ${name(png)}');
      }
      captures.add({
        labels ? 'stage' : 'phase': phase,
        'sourceSha': revision,
        'png': '$phase/${name(png)}',
        'pngSha256': hash(png),
        'sidecar': '$phase/${name(json)}',
        'sidecarSha256': hash(json),
        'render': data,
      });
    }
  }
  final common = <String, Object?>{
    'baselineSha': baseline,
    'featureSha': feature,
  };
  if (labels) {
    final before = requiredEnv('BASELINE_OUTCOME');
    final after = requiredEnv('FEATURE_OUTCOME');
    if (before == 'success' &&
        after == 'success' &&
        (counts['before'] != 1 || counts['after'] != 1)) {
      throw StateError('Expected one capture per phase');
    }
    common.addAll({
      'flutterVersion': env['FLUTTER_VERSION'],
      'host': host(),
      'imageOS': env['ImageOS'],
      'imageVersion': env['ImageVersion'],
      'captureOutcomes': {'before': before, 'after': after},
    });
  } else {
    if (env['PREPARE_OUTCOME'] == 'success' &&
        (counts['before'] == 0 ||
            (env['NEEDS_PATCH'] == 'false' && counts['after'] == 0))) {
      throw StateError('Missing scoped capture');
    }
    final patch = File('${root.path}/generated-and-format.patch');
    common.addAll({
      'host': host(),
      'imageOS': env['ImageOS'],
      'imageVersion': env['ImageVersion'],
      'prepareOutcome': env['PREPARE_OUTCOME'] ?? '',
      'needsGeneratedPatch': env['NEEDS_PATCH'] ?? '',
      'generatedPatchSha256': patch.existsSync() ? hash(patch) : null,
    });
  }
  common['captures'] = captures;
  writeJson(File('${root.path}/capture-manifest.json'), common);
}

void main(List<String> args) {
  if (args.length != 1) {
    throw ArgumentError('Expected first-chat, lint-paths, scoped, or labels');
  }
  final temp = requiredEnv('RUNNER_TEMP');
  switch (args.single) {
    case 'first-chat':
      firstChat(Directory('$temp/issue-1527-ui-evidence'));
    case 'lint-paths':
      lintPaths(
        File('$temp/scoped-verification-generated-paths'),
        requiredEnv('VERIFICATION_BASELINE_SHA'),
      );
    case 'scoped':
      manifest(Directory('$temp/scoped-verification-evidence'), labels: false);
    case 'labels':
      manifest(Directory('$temp/issue-1446-screenshots'), labels: true);
    default:
      throw ArgumentError('Unknown mode: ${args.single}');
  }
}
