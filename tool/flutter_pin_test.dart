import 'dart:io';

void main() {
  final script = File('tool/flutter_pin.dart').absolute.path;
  final packageConfig = File('tool/standalone_package_config.json')
      .absolute
      .path;
  final root = Directory.systemTemp.createTempSync('flutter_pin_test_');
  try {
    ProcessResult run() => Process.runSync(Platform.resolvedExecutable, [
      '--packages=$packageConfig',
      script,
    ], workingDirectory: root.path);

    void expect(bool condition, String message) {
      if (!condition) throw StateError(message);
    }

    var result = run();
    expect(
      result.exitCode != 0 && '${result.stderr}'.contains('.fvmrc'),
      'Missing pin',
    );
    for (final invalid in ['{', '{}', '{"flutter": 4}', '{"flutter": " "}']) {
      File('${root.path}/.fvmrc').writeAsStringSync(invalid);
      result = run();
      expect(
        result.exitCode != 0 && '${result.stderr}'.contains('.fvmrc'),
        'Invalid pin: $invalid',
      );
    }
    File('${root.path}/.fvmrc').writeAsStringSync('{"flutter": "3.50.4"}');
    result = run();
    expect(result.exitCode == 0 && result.stdout == '3.50.4\n', 'Valid pin');
  } finally {
    root.deleteSync(recursive: true);
  }
}
