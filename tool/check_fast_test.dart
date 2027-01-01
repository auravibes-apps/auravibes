import 'package:test/test.dart';

import 'check_fast.dart';

void main() {
  test('sorts wrapped imports with their comments and leaves strings', () {
    const source = '''
// header
import 'b.dart'; // trailing
import 'package:zed/zed.dart'
    show Zed;
// ignore: example
import 'package:app/app.dart';
import 'dart:io';

const text = "import 'package:untouched';";
''';

    expect(sortImportDirectives(source), '''
// header
import 'dart:io';

// ignore: example
import 'package:app/app.dart';
import 'package:zed/zed.dart'
    show Zed;

import 'b.dart'; // trailing

const text = "import 'package:untouched';";
''');
  });

  test('leaves files with directives between imports alone', () {
    const source = "import 'b.dart';\nexport 'c.dart';\nimport 'a.dart';\n";

    expect(sortImportDirectives(source), source);
  });
}
