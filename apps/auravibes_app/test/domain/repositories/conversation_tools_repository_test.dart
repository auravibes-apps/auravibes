import 'package:auravibes_app/data/repositories/conversation_tools_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConversationToolsException', () {
    test('contains message', () {
      const ex = ConversationToolsException('test error');
      expect(ex.message, 'test error');
      expect(ex.cause, isNull);
    });

    test('toString without cause', () {
      const ex = ConversationToolsException('oops');
      expect(ex.toString(), 'ConversationToolsException: oops');
    });

    test('toString reports cause type without leaking details', () {
      final cause = Exception('inner');
      final ex = ConversationToolsException('test', cause: cause);
      expect(ex.cause, same(cause));
      expect(ex.toString(), contains('Caused by: ${cause.runtimeType}'));
      expect(ex.toString(), isNot(contains('inner')));
    });
  });

  group('ConversationToolsValidationException', () {
    test('is a ConversationToolsException', () {
      const ex = ConversationToolsValidationException('bad');
      expect(ex, isA<ConversationToolsException>());
      expect(ex.message, 'bad');
    });
  });
}
