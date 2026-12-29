import 'package:auravibes_app/data/repositories/mcp_servers_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('McpServersException', () {
    test('contains message', () {
      const ex = McpServersException('test error');
      expect(ex.message, 'test error');
      expect(ex.cause, isNull);
    });

    test('toString without cause', () {
      const ex = McpServersException('oops');
      expect(ex.toString(), 'McpServersException: oops');
    });

    test('toString reports cause type without leaking details', () {
      final cause = Exception('inner');
      final ex = McpServersException('test', cause);
      expect(ex.cause, same(cause));
      expect(ex.toString(), contains('Caused by: ${cause.runtimeType}'));
      expect(ex.toString(), isNot(contains('inner')));
    });
  });

  group('McpServerNotFoundException', () {
    test('contains id in message', () {
      const ex = McpServerNotFoundException('mcp-42');
      expect(ex, isA<McpServersException>());
      expect(ex.serverId, 'mcp-42');
      expect(ex.toString(), contains('mcp-42'));
      expect(ex.toString(), contains('not found'));
    });

    test('includes cause when provided', () {
      final cause = Exception('db error');
      final ex = McpServerNotFoundException('mcp-1', cause);
      expect(ex.cause, cause);
    });
  });
}
