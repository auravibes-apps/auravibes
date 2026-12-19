import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('toggles expanded content', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            body: AuraAccordion(
              items: [
                AuraAccordionItem(title: 'Details', child: Text('Content')),
              ],
            ),
          ),
          theme: .new(),
        ),
      ),
    );

    expect(find.text('Content'), findsNothing);

    await tester.tap(find.text('Details'));
    await tester.pump();
    expect(find.text('Content'), findsOneWidget);

    await tester.tap(find.text('Details'));
    await tester.pump();
    expect(find.text('Content'), findsNothing);
  });
}
