import 'package:auravibes_app/data/repositories/model_connection_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ModelConnectionException', () {
    test('contains message', () {
      const ex = ModelConnectionException('test error');
      expect(ex.message, 'test error');
      expect(ex.cause, isNull);
    });

    test('toString without cause', () {
      const ex = ModelConnectionException('oops');
      expect(ex.toString(), 'ModelConnectionException: oops');
    });

    test('toString reports cause type without leaking details', () {
      final cause = Exception('inner');
      final ex = ModelConnectionException('test', cause);
      expect(ex.cause, same(cause));
      expect(ex.toString(), contains('Caused by: ${cause.runtimeType}'));
      expect(ex.toString(), isNot(contains('inner')));
    });
  });

  group('ModelConnectionNoModelsException', () {
    test('contains model id in message', () {
      const ex = ModelConnectionNoModelsException('provider-1');
      expect(ex, isA<ModelConnectionException>());
      expect(ex.modelId, 'provider-1');
      expect(ex.toString(), contains('provider-1'));
      expect(ex.toString(), contains('not found models'));
    });

    test('includes cause when provided', () {
      final cause = Exception('api error');
      final ex = ModelConnectionNoModelsException('p-1', cause);
      expect(ex.cause, cause);
    });
  });

  group('ModelConnectionModelNotFoundException', () {
    test('contains model id in message', () {
      const ex = ModelConnectionModelNotFoundException('model-1');
      expect(ex, isA<ModelConnectionException>());
      expect(ex.modelId, 'model-1');
      expect(ex.toString(), contains('model-1'));
      expect(ex.toString(), contains('not found'));
    });
  });

  group('ModelConnectionNoTypeException', () {
    test('contains model id in message', () {
      const ex = ModelConnectionNoTypeException('model-1');
      expect(ex, isA<ModelConnectionException>());
      expect(ex.modelId, 'model-1');
      expect(ex.toString(), contains('model-1'));
      expect(ex.toString(), contains('has no type'));
    });
  });
}
