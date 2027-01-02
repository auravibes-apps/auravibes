import 'dart:convert';
import 'dart:io';

import 'mcp_benchmark_evidence.dart' as evidence;
import 'patch_linux_webview.dart' as webview;

void main() {
  final root = Directory.systemTemp.createTempSync('embedded_workflow_test_');
  try {
    void expect(bool condition, String message) {
      if (!condition) throw StateError(message);
    }

    File write(String path, String content) {
      final file = File('${root.path}/$path');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
      return file;
    }

    final cmake = write(
      'linux/CMakeLists.txt',
      r'''set(PLUGIN_NAME "flutter_inappwebview_linux_plugin")
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wno-deprecated-literal-operator")
''',
    );
    final source = write(
      'linux/in_app_webview/in_app_webview.cc',
      '''std::optional<std::string> InAppWebView::getMetaThemeColor() const {
  WebKitColor color;
  return std::string(hexColor);
}
''',
    );
    write(
      'linux/include/flutter_inappwebview_linux/flutter_inappwebview_linux_plugin.h',
      'header\n',
    );
    webview.patchLinuxWebview(cmake);
    final patchedCmake = cmake.readAsStringSync();
    final patchedSource = source.readAsStringSync();
    expect(
      patchedCmake.contains('HAS_DEPRECATED_LITERAL_OPERATOR_FLAG'),
      'Missing compiler guard',
    );
    expect(
      patchedSource.contains('return std::nullopt;'),
      'Missing WebKit fallback',
    );
    expect(
      File(
            '${root.path}/linux/include/flutter_inappwebview_linux_fx/flutter_inappwebview_linux_plugin.h',
          ).readAsStringSync() ==
          'header\n',
      'Header copy',
    );
    webview.patchLinuxWebview(cmake);
    expect(
      cmake.readAsStringSync() == patchedCmake &&
          source.readAsStringSync() == patchedSource,
      'Patch must be repeatable',
    );
    cmake.writeAsStringSync('unexpected');
    try {
      webview.patchLinuxWebview(cmake);
      throw StateError('Expected invalid target rejection');
    } on StateError catch (error) {
      expect(
        '$error'.contains('Unexpected Linux plugin target'),
        'Wrong target error',
      );
    }

    final output = Directory('${root.path}/evidence')..createSync();
    for (final name in [
      'revision.txt',
      'runner.txt',
      'environment.json',
      'flutter-version.json',
      'correctness.log',
    ]) {
      write('evidence/$name', name == 'revision.txt' ? 'abc\n' : 'present\n');
    }
    write('evidence/correctness-status.txt', '0\n');
    for (var run = 1; run <= 5; run++) {
      final label = 'baseline-$run';
      final records = <String>[];
      for (final backend in ['sqlite-memory', 'sqlite-background-file']) {
        for (final size in [10, 100, 1000]) {
          for (final percent in [0, 10, 100]) {
            records.add(
              jsonEncode({
                'workload': 'mcp_catalog_refresh',
                'backend': backend,
                'catalogSize': size,
                'changedTools': size * percent ~/ 100,
                'revision': 'abc',
                'run': label,
                'sampleCount': 7,
                'samples': List.filled(7, 1),
              }),
            );
          }
        }
      }
      write(
        'evidence/$label.log',
        records.map((record) => 'prefix $record\n').join(),
      );
      write('evidence/$label-status.txt', '0\n');
    }
    expect(evidence.validate(output, 'abc').isEmpty, 'Valid benchmark records');
    expect(
      File('${output.path}/baseline-1.jsonl').readAsLinesSync().length == 18,
      'Evidence extraction',
    );
    final log = File('${output.path}/baseline-1.log');
    final lines = log.readAsLinesSync();
    log.writeAsStringSync('${lines.skip(1).join('\n')}\n');
    expect(
      evidence
          .validate(output, 'abc')
          .any((error) => error.contains('18 workload cases')),
      'Missing workload rejection',
    );
    log.writeAsStringSync(
      '${lines.join('\n')}\nprefix {"workload":"mcp_catalog_refresh"\n',
    );
    expect(
      evidence
          .validate(output, 'abc')
          .any((error) => error.contains('invalid record')),
      'Malformed record rejection',
    );
    log.writeAsStringSync('${lines.join('\n')}\n${lines.first}\n');
    expect(
      evidence
          .validate(output, 'abc')
          .any((error) => error.contains('18 workload cases')),
      'Duplicate workload rejection',
    );
  } finally {
    root.deleteSync(recursive: true);
  }
}
