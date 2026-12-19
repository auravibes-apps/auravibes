import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders code with an accessible summary', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            body: AuraCodeBlock(
              code: 'print("Hello")',
              language: 'dart',
              semanticLabel: 'Example code',
            ),
          ),
          theme: .new(),
        ),
      ),
    );

    expect(find.text('print("Hello")'), findsOneWidget);
    expect(find.bySemanticsLabel('Example code'), findsOneWidget);
  });
}
