import 'package:auravibes_app/data/repositories/workspace_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WorkspaceException', () {
    test('contains message', () {
      const ex = WorkspaceException('test error');
      expect(ex.message, 'test error');
      expect(ex.cause, isNull);
    });

    test('toString without cause', () {
      const ex = WorkspaceException('oops');
      expect(ex.toString(), 'WorkspaceException: oops');
    });

    test('toString reports cause type without leaking details', () {
      final cause = Exception('inner');
      final ex = WorkspaceException('test', cause: cause);
      expect(ex.cause, same(cause));
      expect(ex.toString(), contains('Caused by: ${cause.runtimeType}'));
      expect(ex.toString(), isNot(contains('inner')));
    });
  });

  group('WorkspaceValidationException', () {
    test('is a WorkspaceException', () {
      const ex = WorkspaceValidationException(
        'bad',
        localizationKey: 'test.validation_failed',
      );
      expect(ex.localizationKey, 'test.validation_failed');
      expect(ex, isA<WorkspaceException>());
      expect(ex.message, 'bad');
    });
  });

  group('WorkspaceNotFoundException', () {
    test('contains id in message', () {
      const ex = WorkspaceNotFoundException('ws-42');
      expect(ex, isA<WorkspaceException>());
      expect(ex.workspaceId, 'ws-42');
      expect(ex.toString(), contains('ws-42'));
      expect(ex.toString(), contains('not found'));
    });

    test('includes cause when provided', () {
      final cause = Exception('db error');
      final ex = WorkspaceNotFoundException('ws-1', cause: cause);
      expect(ex.cause, cause);
    });
  });
}
