import 'package:auravibes_app/data/repositories/conversation_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConversationException', () {
    test('contains message', () {
      const ex = ConversationException('test error');
      expect(ex.message, 'test error');
      expect(ex.cause, isNull);
    });

    test('toString without cause', () {
      const ex = ConversationException('oops');
      expect(ex.toString(), 'ConversationException: oops');
    });

    test('toString reports cause type without leaking details', () {
      final cause = Exception('inner');
      final ex = ConversationException('test', cause);
      expect(ex.cause, same(cause));
      expect(ex.toString(), contains('Caused by: ${cause.runtimeType}'));
      expect(ex.toString(), isNot(contains('inner')));
      expect(ex.toString(), contains('test'));
    });
  });

  group('ConversationValidationException', () {
    test('is a ConversationException', () {
      const ex = ConversationValidationException('bad data');
      expect(ex, isA<ConversationException>());
      expect(ex.message, 'bad data');
    });
  });

  group('ConversationNotFoundException', () {
    test('contains id in message', () {
      const ex = ConversationNotFoundException('c-42');
      expect(ex, isA<ConversationException>());
      expect(ex.conversationId, 'c-42');
      expect(ex.toString(), contains('c-42'));
      expect(ex.toString(), contains('not found'));
    });

    test('includes cause when provided', () {
      final cause = Exception('db error');
      final ex = ConversationNotFoundException('c-1', cause);
      expect(ex.cause, cause);
      expect(ex.toString(), contains('Caused by:'));
    });
  });
}
