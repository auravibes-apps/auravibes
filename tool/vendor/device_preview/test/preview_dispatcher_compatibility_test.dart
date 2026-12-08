import 'dart:ui' as ui;

import 'package:device_preview/src/binding/preview_platform_dispatcher.dart';
import 'package:device_preview/src/binding/preview_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('forwards engine cache resets to the host dispatcher', () {
    final host = _HostDispatcher();
    final dispatcher = PreviewPlatformDispatcher(
      host: host,
      state: PreviewState(),
    );

    dispatcher.resetInternalState();

    expect(host.resetCount, 1);
  });
}

class _HostDispatcher implements ui.PlatformDispatcher {
  int resetCount = 0;

  @override
  ui.FlutterView? get implicitView => null;

  @override
  void resetInternalState() => resetCount++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
