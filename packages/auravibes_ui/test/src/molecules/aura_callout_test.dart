import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders an icon, title, and description', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            body: AuraCallout(
              title: 'Heads up',
              description: 'This needs attention.',
              icon: Icons.info,
              tint: .warning,
            ),
          ),
          theme: .new(),
        ),
      ),
    );

    expect(find.text('Heads up'), findsOneWidget);
    expect(find.text('This needs attention.'), findsOneWidget);
    expect(find.byIcon(Icons.info), findsOneWidget);
  });
}
