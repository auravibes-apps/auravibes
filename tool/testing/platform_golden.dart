import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';

void configurePlatformGoldens() {
  if (kIsWeb || !Platform.isMacOS) return;
  final comparator = goldenFileComparator;
  if (comparator is! LocalFileComparator) return;
  goldenFileComparator = _MacGoldenComparator(comparator.basedir);
}

class _MacGoldenComparator extends LocalFileComparator {
  _MacGoldenComparator(Uri basedir) : super(basedir.resolve('test.dart'));

  @override
  Uri getTestUri(Uri key, int? version) {
    final uri = super.getTestUri(key, version);
    return uri.replace(
      path: uri.path.replaceFirst(RegExp(r'\.png$'), '.macos.png'),
    );
  }
}
