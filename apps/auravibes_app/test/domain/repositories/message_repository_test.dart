import 'package:auravibes_app/data/repositories/message_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MessageException', () {
    test('contains message', () {
      const ex = MessageException('test error');
      expect(ex.message, 'test error');
      expect(ex.cause, isNull);
    });

    test('toString without cause', () {
      const ex = MessageException('oops');
      expect(ex.toString(), 'MessageException: oops');
    });

    test('toString reports cause type without leaking details', () {
      final cause = Exception('inner');
      final ex = MessageException('test', cause);
      expect(ex.cause, same(cause));
      expect(ex.toString(), contains('Caused by: ${cause.runtimeType}'));
      expect(ex.toString(), isNot(contains('inner')));
    });
  });

  group('MessageValidationException', () {
    test('is a MessageException', () {
      const ex = MessageValidationException('bad');
      expect(ex, isA<MessageException>());
      expect(ex.message, 'bad');
    });
  });

  group('MessageNotFoundException', () {
    test('contains id in message', () {
      const ex = MessageNotFoundException('m-42');
      expect(ex, isA<MessageException>());
      expect(ex.messageId, 'm-42');
      expect(ex.toString(), contains('m-42'));
      expect(ex.toString(), contains('not found'));
    });

    test('includes cause when provided', () {
      final cause = Exception('db error');
      final ex = MessageNotFoundException('m-1', cause);
      expect(ex.cause, cause);
    });
  });
}
