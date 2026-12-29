import 'package:auravibes_app/data/repositories/workspace_tools_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WorkspaceToolsException', () {
    test('contains message', () {
      const ex = WorkspaceToolsException('test error');
      expect(ex.message, 'test error');
      expect(ex.cause, isNull);
    });

    test('toString without cause', () {
      const ex = WorkspaceToolsException('oops');
      expect(ex.toString(), 'WorkspaceToolsException: oops');
    });

    test('toString reports cause type without leaking details', () {
      final cause = Exception('inner');
      final ex = WorkspaceToolsException('test', cause);
      expect(ex.cause, same(cause));
      expect(ex.toString(), contains('Caused by: ${cause.runtimeType}'));
      expect(ex.toString(), isNot(contains('inner')));
    });
  });

  group('WorkspaceToolsValidationException', () {
    test('is a WorkspaceToolsException', () {
      const ex = WorkspaceToolsValidationException('bad');
      expect(ex, isA<WorkspaceToolsException>());
      expect(ex.message, 'bad');
    });
  });
}
