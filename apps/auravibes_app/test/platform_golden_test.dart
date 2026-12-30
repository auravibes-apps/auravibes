import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('golden paths use the host platform baseline', () {
    final path = goldenFileComparator.getTestUri(
      .parse('goldens/example.png'),
      2,
    );

    expect(
      path.toString(),
      !kIsWeb && Platform.isMacOS
          ? 'goldens/example.2.macos.png'
          : 'goldens/example.2.png',
    );
  });
}
