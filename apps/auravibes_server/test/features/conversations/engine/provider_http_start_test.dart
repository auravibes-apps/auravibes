import 'dart:async';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('request start does not wait for the provider response', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final received = Completer<void>();
    final release = Completer<void>();
    final serving = server.first.then((incoming) async {
      await incoming.drain<void>();
      received.complete();
      await release.future;
      await incoming.response.close();
    });
    final client = HttpClient();
    try {
      final request = await client.postUrl(
        Uri.parse('http://127.0.0.1:${server.port}/'),
      );
      request.write('private body');
      var completed = false;
      final response = request.close().then((value) {
        completed = true;
        return value;
      });
      await received.future.timeout(const Duration(seconds: 5));
      expect(completed, isFalse);
      release.complete();
      await response.timeout(const Duration(seconds: 5));
      await serving;
    } finally {
      if (!release.isCompleted) release.complete();
      client.close(force: true);
      await server.close(force: true);
    }
  });
}
