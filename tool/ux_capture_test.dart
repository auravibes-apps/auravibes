import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'ux_capture.dart';

void main() {
  late Directory temp;
  late String root;
  late String output;
  void git(List<String> args) {
    final result = Process.runSync('git', ['-C', root, ...args]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  }

  setUp(() {
    temp = Directory.systemTemp.createTempSync('ux-capture-');
    root = p.join(temp.path, 'repo');
    output = p.join(temp.path, 'captures');
    File(p.join(root, 'apps/auravibes_app/test/example_test.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('// fixture\n');
    git(['init', '-q']);
    git(['config', 'user.name', 'Fixture']);
    git(['config', 'user.email', 'fixture@example.invalid']);
    git(['add', '.']);
    git(['commit', '-qm', 'base']);
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test('captures verified provenance and rejects tampered sidecars', () {
    final result = capture(
      root,
      'test/example_test.dart',
      'example',
      output,
      'HEAD',
      'base',
      'none',
      runFlutter: (command, cwd) {
        final encoded = command
            .singleWhere(
              (arg) => arg.startsWith('--dart-define=UX_CAPTURE_PROVENANCE='),
            )
            .split('UX_CAPTURE_PROVENANCE=')
            .last;
        final source = jsonDecode(encoded) as Map;
        File(p.join(output, '001.png'))
            .writeAsBytesSync([137, 80, 78, 71, 13, 10, 26, 10]);
        File(p.join(output, '001.json')).writeAsStringSync(
          jsonEncode({
            'sourceProvenance': source,
            'sourceFingerprint': source['workingTreeFingerprint'],
          }),
        );
        return 0;
      },
    );
    expect(result['kind'], 'base');
    expect(verifyCapture(output).$1, 1);
    File(p.join(output, '001.json'))
        .writeAsStringSync('{"sourceFingerprint":"declared-only"}');
    expect(() => verifyCapture(output), throwsArgumentError);
  });

  test('rejects dirty base, fixture overlays, failures and source changes', () {
    expect(
      () => captureProvenance(root, 'HEAD', 'mixed', 'none'),
      throwsArgumentError,
    );
    File(p.join(root, 'apps/auravibes_app/test/example_test.dart'))
        .writeAsStringSync('changed');
    expect(
      () => captureProvenance(root, 'HEAD', 'base', 'none'),
      throwsArgumentError,
    );
    expect(
      () => capture(
        root,
        'test/example_test.dart',
        'example',
        output,
        'HEAD',
        'candidate',
        'none',
      ),
      throwsArgumentError,
    );
    git(['checkout', '--', '.']);
    expect(
      () => capture(
        root,
        'test/example_test.dart',
        'example',
        output,
        'HEAD',
        'base',
        'none',
        runFlutter: (_, _) => 1,
      ),
      throwsArgumentError,
    );
    Directory(output).deleteSync(recursive: true);
    expect(
      () => capture(
        root,
        'test/example_test.dart',
        'example',
        output,
        'HEAD',
        'base',
        'none',
        runFlutter: (_, _) {
          File(p.join(root, 'untracked')).writeAsStringSync('changed');
          return 0;
        },
      ),
      throwsArgumentError,
    );
  });

  test(
    'rejects invalid images, missing sidecars and output inside the repo',
    () {
      Directory(output).createSync();
      final image = File(p.join(output, '001.png'))
        ..writeAsStringSync('not a PNG');
      expect(() => verifyCapture(output), throwsArgumentError);
      image.writeAsBytesSync([137, 80, 78, 71, 13, 10, 26, 10]);
      expect(() => verifyCapture(output), throwsArgumentError);
      final alias = Link(p.join(temp.path, 'repo-alias'))..createSync(root);
      expect(
        () => capture(
          root,
          'test/example_test.dart',
          'example',
          p.join(alias.path, 'captures'),
          'HEAD',
          'base',
          'none',
        ),
        throwsArgumentError,
      );
    },
    skip: Platform.isWindows,
  );
}
