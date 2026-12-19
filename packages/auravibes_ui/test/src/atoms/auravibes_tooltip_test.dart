import 'package:auravibes_ui/src/atoms/aura_tooltip.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuraTooltip', () {
    testWidgets('shows the focused tooltip during keyboard navigation', (
      tester,
    ) async {
      final previous = FocusManager.instance.highlightStrategy;
      FocusManager.instance.highlightStrategy = .alwaysTraditional;
      addTearDown(() => FocusManager.instance.highlightStrategy = previous);
      final firstFocus = FocusNode();
      final secondFocus = FocusNode();
      addTearDown(firstFocus.dispose);
      addTearDown(secondFocus.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AuraTooltip(
                  message: 'First tooltip',
                  child: TextButton(
                    onPressed: firstFocus.requestFocus,
                    focusNode: firstFocus,
                    child: const Text('First'),
                  ),
                ),
                AuraTooltip(
                  message: 'Second tooltip',
                  child: TextButton(
                    onPressed: secondFocus.requestFocus,
                    focusNode: secondFocus,
                    child: const Text('Second'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      firstFocus.requestFocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('First tooltip'), findsOneWidget);

      secondFocus.requestFocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('First tooltip'), findsNothing);
      expect(find.text('Second tooltip'), findsOneWidget);

      secondFocus.unfocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Second tooltip'), findsNothing);
    });

    testWidgets('does not show a tooltip from touch focus alone', (
      tester,
    ) async {
      final previous = FocusManager.instance.highlightStrategy;
      FocusManager.instance.highlightStrategy = .alwaysTouch;
      addTearDown(() => FocusManager.instance.highlightStrategy = previous);
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuraTooltip(
              message: 'Tooltip text',
              child: TextButton(
                onPressed: focusNode.requestFocus,
                focusNode: focusNode,
                child: const Text('Target'),
              ),
            ),
          ),
        ),
      );
      focusNode.requestFocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tooltip text'), findsNothing);
    });

    testWidgets('shows styled default tooltip on long press', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AuraTooltip(
              message: 'Tooltip text',
              child: Text('Target'),
              showDuration: .new(milliseconds: 100),
            ),
          ),
        ),
      );

      expect(find.text('Target'), findsOneWidget);
      expect(find.text('Tooltip text'), findsNothing);

      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.message, 'Tooltip text');
      expect(tooltip.showDuration, const Duration(milliseconds: 100));
      expect(tooltip.waitDuration, Duration.zero);
      expect(tooltip.preferBelow, isTrue);
      expect(tooltip.decoration, isA<BoxDecoration>());
      expect(
        tooltip.padding,
        const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      );
      expect(tooltip.textStyle?.fontSize, 12);
      expect(tooltip.textStyle?.fontWeight, FontWeight.w500);

      await tester.longPress(find.text('Target'));
      await tester.pump();

      expect(find.text('Tooltip text'), findsOneWidget);
    });

    testWidgets('shows tooltip above target when requested', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AuraTooltip(
              message: 'Above',
              child: Text('Target'),
              preferBelow: false,
            ),
          ),
        ),
      );

      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.preferBelow, isFalse);

      await tester.longPress(find.text('Target'));
      await tester.pump();

      expect(find.text('Above'), findsOneWidget);
    });
  });
}
