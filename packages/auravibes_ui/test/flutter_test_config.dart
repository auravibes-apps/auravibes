import 'dart:async';

import '../../../tool/testing/ci_widget_test_timeout.dart';
import '../../../tool/testing/platform_golden.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  configureCiWidgetTestTimeout();
  configurePlatformGoldens();
  await testMain();
}
