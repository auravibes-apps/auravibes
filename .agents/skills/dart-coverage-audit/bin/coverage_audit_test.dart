import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  late Directory temp;
  late File lcov;
  const script = '.agents/skills/dart-coverage-audit/bin/coverage_audit.dart';

  ProcessResult audit([List<String> args = const []]) => Process.runSync(
    Platform.resolvedExecutable,
    [script, '--lcov', lcov.path, ...args],
  );

  setUp(() {
    temp = Directory.systemTemp.createTempSync('coverage-audit-');
    lcov = File('${temp.path}/lcov.info')
      ..writeAsStringSync('''
SF:lib/low.dart
DA:1,0
DA:2,1
end_of_record
SF:lib/generated.g.dart
DA:1,1
end_of_record
SF:lib/low.dart
DA:3,0
end_of_record
SF:lib/high.dart
DA:1,1
DA:2,1
end_of_record
''');
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test('reports aggregated lines, ordered files, filters and JSON', () {
    final jsonPath = '${temp.path}/nested/report.json';
    final result = audit([
      '--exclude-generated',
      '--min-lines',
      '2',
      '--top',
      '1',
      '--json-out',
      jsonPath,
    ]);
    expect(result.exitCode, 0);
    expect(
      result.stdout,
      'OVERALL 60.00% (3/5)\nFILES 2\nTHRESHOLD 60.00%\n'
      'BELOW_THRESHOLD 1\n\nLOWEST_1\n 33.33%\t   1/3   \tlib/low.dart\n'
      '\nFILES_BELOW_60.00\n 33.33%\t   1/3   \tlib/low.dart\n',
    );
    final report =
        jsonDecode(File(jsonPath).readAsStringSync()) as Map<String, dynamic>;
    expect(report['overall_percent'], 60);
    expect(report['total_hits'], 3);
    expect(report['total_found'], 5);
    expect(report['file_count'], 2);
    expect(report['lowest_files'], [
      {'path': 'lib/low.dart', 'hits': 1, 'found': 3, 'percent': 1 / 3 * 100},
    ]);
    expect(report['filters'], {'exclude_generated': true, 'min_lines': 2});
  });

  test('fails both coverage gates and preserves their diagnostics', () {
    final result = audit([
      '--fail-under-overall',
      '90',
      '--fail-if-any-below-threshold',
    ]);
    expect(result.exitCode, 1);
    expect(
      result.stderr,
      'GATE_FAIL overall 66.67% < 90.00%\n'
      'GATE_FAIL 1 files below 60.00%\n',
    );
  });

  test('rejects empty, malformed and fully filtered input', () {
    lcov.writeAsStringSync('');
    var result = audit();
    expect(result.exitCode, 2);
    expect(result.stderr, contains('No file coverage records found'));
    lcov.writeAsStringSync('SF:file.dart\nDA:1\n');
    result = audit();
    expect(result.exitCode, 2);
    expect(result.stderr, contains('Malformed DA entry: DA:1'));
    lcov.writeAsStringSync('SF:file.dart\nDA:1,invalid\n');
    result = audit();
    expect(result.exitCode, 2);
    expect(result.stderr, contains('Invalid DA entry'));
    lcov.writeAsStringSync('SF:file.g.dart\nDA:1,1\n');
    result = audit(['--exclude-generated']);
    expect(result.exitCode, 2);
    expect(result.stderr, contains('no files remain after filters'));
  });

  test('rejects invalid options and missing files', () {
    expect(audit(['--top', '0']).exitCode, 2);
    expect(audit(['--threshold', '101']).exitCode, 2);
    lcov.deleteSync();
    final result = audit();
    expect(result.exitCode, 2);
    expect(result.stderr, contains('LCOV file not found'));
  });
}
