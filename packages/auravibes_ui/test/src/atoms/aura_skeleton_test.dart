import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders a circular accessible placeholder', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            body: AuraSkeleton(
              width: 24,
              height: 24,
              circular: true,
              semanticLabel: 'Loading',
            ),
          ),
          theme: .new(),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    expect(tester.getSize(find.byType(AuraSkeleton)), const Size(24, 24));
  });
}
