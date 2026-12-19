import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lays out flexible and fixed items', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            body: SizedBox(
              width: 200,
              child: AuraRow(
                children: [
                  AuraFlexItem(child: Text('Flexible')),
                  AuraSpacer(size: 12),
                  Text('Trailing'),
                ],
              ),
            ),
          ),
          theme: .new(),
        ),
      ),
    );

    expect(find.text('Flexible'), findsOneWidget);
    expect(find.text('Trailing'), findsOneWidget);
  });
}
