import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'validation_evidence.dart';

const _png = [137, 80, 78, 71, 13, 10, 26, 10];
const _kinds = {'base', 'candidate', 'mixed', 'iteration'};

Map<String, Object> captureProvenance(
  String root,
  String base,
  String kind,
  String fixtureOverlay,
) {
  final source = repositoryContext(root);
  final result = Process.runSync('git', [
    '-C',
    source.root,
    'rev-parse',
    '--verify',
    '--end-of-options',
    '$base^{commit}',
  ]);
  if (result.exitCode != 0) {
    throw ArgumentError('base revision does not resolve to a commit');
  }
  final baseRevision = (result.stdout as String).trim();
  final overlay = fixtureOverlay.trim();
  if (!_kinds.contains(kind)) throw ArgumentError('invalid capture kind');
  if (overlay.isEmpty) {
    throw ArgumentError("describe the fixture overlay, or use 'none'");
  }
  if (kind == 'mixed' && overlay.toLowerCase() == 'none') {
    throw ArgumentError('mixed captures require a fixture overlay description');
  }
  if (kind == 'base' && overlay.toLowerCase() != 'none') {
    throw ArgumentError(
      'base captures cannot include a fixture overlay; use mixed',
    );
  }
  if (kind == 'base' && (source.dirty || source.head != baseRevision)) {
    throw ArgumentError(
      'base captures require a clean checkout of the base revision',
    );
  }
  return {
    'baseRevision': baseRevision,
    'headRevision': source.head,
    'workingTreeFingerprint': source.fingerprint,
    'dirty': source.dirty,
    'fixtureOverlay': overlay,
    'kind': kind,
  };
}

bool _validProvenance(Object? value) {
  if (value is! Map) return false;
  final revision = RegExp(r'^(?:[0-9a-f]{40}|[0-9a-f]{64})$');
  final fingerprint = RegExp(r'^[0-9a-f]{64}$');
  if (value['baseRevision'] is! String ||
      !revision.hasMatch(value['baseRevision'] as String) ||
      value['headRevision'] is! String ||
      !revision.hasMatch(value['headRevision'] as String) ||
      value['workingTreeFingerprint'] is! String ||
      !fingerprint.hasMatch(value['workingTreeFingerprint'] as String) ||
      value['dirty'] is! bool ||
      !_kinds.contains(value['kind'])) {
    return false;
  }
  final overlay = value['fixtureOverlay'];
  if (overlay is! String || overlay.trim().isEmpty) return false;
  if (value['kind'] == 'mixed' && overlay.toLowerCase() == 'none') return false;
  return value['kind'] != 'base' ||
      (value['dirty'] == false &&
          value['headRevision'] == value['baseRevision'] &&
          overlay.toLowerCase() == 'none');
}

(int, Map<String, dynamic>) verifyCapture(
  String output, {
  Map<String, Object>? expected,
}) {
  final dir = Directory(output);
  if (!dir.existsSync()) {
    throw ArgumentError('capture directory does not exist');
  }
  final images =
      dir
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((file) => file.path.endsWith('.png'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  if (images.isEmpty) throw ArgumentError('capture produced no PNG images');
  var recorded = expected == null ? null : Map<String, dynamic>.from(expected);
  for (final image in images) {
    final bytes = image.readAsBytesSync();
    if (bytes.length < _png.length ||
        !_png.asMap().entries.every(
          (entry) => bytes[entry.key] == entry.value,
        )) {
      throw ArgumentError('invalid PNG image: ${p.basename(image.path)}');
    }
    final sidecar = File(p.setExtension(image.path, '.json'));
    if (!sidecar.existsSync()) {
      throw ArgumentError('missing sidecar for ${p.basename(image.path)}');
    }
    Object? metadata;
    try {
      metadata = jsonDecode(sidecar.readAsStringSync());
    } on Object {
      throw ArgumentError('invalid sidecar for ${p.basename(image.path)}');
    }
    final provenance = metadata is Map ? metadata['sourceProvenance'] : null;
    if (!_validProvenance(provenance)) {
      throw ArgumentError(
        'incorrect provenance in sidecar for ${p.basename(image.path)}',
      );
    }
    recorded ??= Map<String, dynamic>.from(provenance as Map);
    final actual = Map<String, dynamic>.from(provenance as Map);
    if (actual.length != recorded.length ||
        !actual.keys.every((key) => actual[key] == recorded![key]) ||
        (metadata! as Map)['sourceFingerprint'] !=
            actual['workingTreeFingerprint']) {
      throw ArgumentError(
        'incorrect provenance in sidecar for ${p.basename(image.path)}',
      );
    }
  }
  return (images.length, recorded!);
}

typedef FlutterRunner = int Function(List<String>, String);

Map<String, Object> capture(
  String rootPath,
  String test,
  String name,
  String outputPath,
  String base,
  String kind,
  String fixtureOverlay, {
  FlutterRunner? runFlutter,
}) {
  final root = Directory(rootPath).resolveSymbolicLinksSync();
  final app = p.join(root, 'apps', 'auravibes_app');
  final testFile = File(p.join(app, test));
  if (!testFile.existsSync()) {
    throw ArgumentError(
      'test must be an existing file under apps/auravibes_app/test',
    );
  }
  final testPath = testFile.resolveSymbolicLinksSync();
  if (!p.isWithin(p.join(app, 'test'), testPath)) {
    throw ArgumentError(
      'test must be an existing file under apps/auravibes_app/test',
    );
  }
  if (name.trim().isEmpty) throw ArgumentError('a test name is required');
  final output = resolvePath(outputPath);
  if (p.equals(root, output) || p.isWithin(root, output)) {
    throw ArgumentError('capture output must be outside the repository');
  }
  final outputDir = Directory(output);
  if (FileSystemEntity.typeSync(output) != FileSystemEntityType.notFound &&
      (!outputDir.existsSync() || outputDir.listSync().isNotEmpty)) {
    throw ArgumentError('capture output must be an empty directory');
  }
  final provenance = captureProvenance(root, base, kind, fixtureOverlay);
  final status = Process.runSync('git', [
    '-C',
    root,
    'status',
    '--porcelain',
    '--untracked-files=all',
    '--',
    p.relative(testPath, from: root),
    'apps/auravibes_app/test/helpers',
  ]);
  if (status.exitCode != 0) {
    throw ArgumentError('could not inspect the fixture overlay');
  }
  if ((status.stdout as String).isNotEmpty &&
      (provenance['fixtureOverlay']! as String).toLowerCase() == 'none') {
    throw ArgumentError('describe the changed fixture overlay');
  }
  outputDir.createSync(recursive: true);
  final fingerprint =
      '--dart-define=UX_SOURCE_FINGERPRINT='
      '${provenance['workingTreeFingerprint']}';
  final command = [
    'fvm',
    'flutter',
    'test',
    p.relative(testPath, from: app),
    '--no-pub',
    '--concurrency=1',
    '--plain-name=$name',
    '--dart-define=UX_CAPTURE_DIR=$output',
    fingerprint,
    '--dart-define=UX_CAPTURE_PROVENANCE=${jsonEncode(provenance)}',
  ];
  int code;
  if (runFlutter != null) {
    code = runFlutter(command, app);
  } else {
    final result = Process.runSync(
      command.first,
      command.sublist(1),
      workingDirectory: app,
    );
    stdout.write(result.stdout);
    stderr.write(result.stderr);
    code = result.exitCode;
  }
  if (code != 0) {
    throw ArgumentError('Flutter capture failed with exit code $code');
  }
  final after = repositoryContext(root);
  if (after.head != provenance['headRevision'] ||
      after.fingerprint != provenance['workingTreeFingerprint']) {
    throw ArgumentError('source changed during capture; discard the images');
  }
  verifyCapture(output, expected: provenance);
  return provenance;
}

void main(List<String> args) {
  try {
    final options = <String, String>{};
    for (var i = 0; i < args.length; i++) {
      if (!{
            '--verify',
            '--test',
            '--name',
            '--output',
            '--base',
            '--kind',
            '--fixture-overlay',
          }.contains(args[i]) ||
          i + 1 >= args.length) {
        throw ArgumentError('invalid capture options');
      }
      options[args[i]] = args[++i];
    }
    final verify = options['--verify'];
    late final int count;
    late final Map<String, dynamic> provenance;
    if (verify != null) {
      if (options.length != 1) {
        throw ArgumentError('--verify cannot be combined with capture options');
      }
      (count, provenance) = verifyCapture(verify);
    } else {
      if (options.length != 6) {
        throw ArgumentError(
          'capture requires --test, --name, --output, --base, --kind '
          'and --fixture-overlay',
        );
      }
      final root = p.dirname(p.dirname(Platform.script.toFilePath()));
      capture(
        root,
        options['--test']!,
        options['--name']!,
        options['--output']!,
        options['--base']!,
        options['--kind']!,
        options['--fixture-overlay']!,
      );
      (count, provenance) = verifyCapture(options['--output']!);
    }
    stdout.writeln(
      "Verified $count ${provenance['kind']} image(s): "
      "base ${provenance['baseRevision']}, head ${provenance['headRevision']}, "
      "dirty=${provenance['dirty']}, fixture overlay: "
      "${provenance['fixtureOverlay']}",
    );
  } on Object catch (error) {
    stderr.writeln('ux-capture: $error');
    exitCode = 1;
  }
}
