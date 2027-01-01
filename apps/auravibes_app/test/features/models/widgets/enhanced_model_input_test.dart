import 'package:auravibes_app/features/models/widgets/enhanced_model_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/test_app.dart';

void main() {
  group('ModelInputFieldType', () {
    test('has name, key, url values', () {
      expect(ModelInputFieldType.values, contains(ModelInputFieldType.name));
      expect(ModelInputFieldType.values, contains(ModelInputFieldType.key));
      expect(ModelInputFieldType.values, contains(ModelInputFieldType.url));
    });

    test('has exactly 3 values', () {
      expect(ModelInputFieldType.values.length, 3);
    });

    test('name index is 0', () {
      expect(ModelInputFieldType.name.index, 0);
    });

    test('key index is 1', () {
      expect(ModelInputFieldType.key.index, 1);
    });

    test('url index is 2', () {
      expect(ModelInputFieldType.url.index, 2);
    });
  });

  group('EnhancedModelInput', () {
    test('constructor sets required properties', () {
      const widget = EnhancedModelInput(workspaceId: 'ws-1', fieldType: .name);
      expect(widget.workspaceId, 'ws-1');
      expect(widget.fieldType, ModelInputFieldType.name);
      expect(widget.focusNode, isNull);
      expect(widget.onSubmitted, isNull);
    });

    test('constructor accepts all field types', () {
      for (final type in ModelInputFieldType.values) {
        final widget = EnhancedModelInput(workspaceId: 'ws-1', fieldType: type);
        expect(widget.fieldType, type);
      }
    });

    test('constructor accepts optional params', () {
      final focusNode = FocusNode();
      void onSubmitted() {
        final _ = Object();
      }

      final widget = EnhancedModelInput(
        workspaceId: 'ws-1',
        fieldType: .key,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
      );
      expect(widget.focusNode, focusNode);
      expect(widget.onSubmitted, onSubmitted);
    });

    test('constructor accepts key', () {
      const widget = EnhancedModelInput(
        workspaceId: 'ws-1',
        fieldType: .url,
        key: .new('test'),
      );
      expect(widget.key, const Key('test'));
    });

    test('is a HookConsumerWidget', () {
      const widget = EnhancedModelInput(workspaceId: 'ws-1', fieldType: .name);
      expect(widget, isA<HookConsumerWidget>());
    });

    test('is const constructable', () {
      const widget = EnhancedModelInput(workspaceId: 'ws-1', fieldType: .name);
      expect(widget.workspaceId, 'ws-1');
    });

    for (final (:fieldType, :error) in const [
      (fieldType: ModelInputFieldType.name, error: 'Name is required'),
      (fieldType: ModelInputFieldType.key, error: 'API key is required'),
    ]) {
      testWidgets('shows "$error" only after the field was edited', (
        tester,
      ) async {
        await tester.runAsync(() async {
          await tester.pumpWidget(
            TestableApp(
              child: Scaffold(
                body: EnhancedModelInput(
                  workspaceId: 'ws-1',
                  fieldType: fieldType,
                ),
              ),
            ),
          );
        });
        final _ = await tester.pumpAndSettle();
        final input = find.byType(EditableText);
        expect(input, findsOneWidget);
        expect(find.text(error), findsNothing);

        await tester.enterText(input, 'typed value');
        final _ = await tester.pumpAndSettle();
        await tester.enterText(input, '');
        final _ = await tester.pumpAndSettle();
        expect(find.text(error), findsOneWidget);
      });
    }
  });
}
