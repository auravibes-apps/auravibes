// Required: Tests use intentional no-op callbacks.

import 'package:auravibes_ui/src/molecules/aura_checkbox.dart';
import 'package:auravibes_ui/src/tokens/aura_theme.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuraCheckbox', () {
    testWidgets('does not use Material Checkbox widget', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: false,
                onChanged: (_) {
                  return;
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(FocusableActionDetector), findsOneWidget);
      expect(find.byType(GestureDetector), findsOneWidget);
    });

    testWidgets('exposes its semantic label', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: false,
                onChanged: (_) {
                  return;
                },
                semanticLabel: 'Accept terms',
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Accept terms'), findsOneWidget);
    });

    testWidgets('exposes a caller-provided semantic label', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: false,
                onChanged: (_) {
                  return;
                },
                semanticLabel: 'Notifications',
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Notifications'), findsOneWidget);
    });

    testWidgets('calls onChanged with toggled value when tapped', (
      tester,
    ) async {
      bool? selectedValue;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: false,
                onChanged: (value) => selectedValue = value,
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.byType(AuraCheckbox));
      final _ = await tester.pumpAndSettle();

      expect(selectedValue, isTrue);
    });

    testWidgets('renders selected mark without a Material icon font', (
      tester,
    ) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: true,
                onChanged: (_) {
                  return;
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.byType(Icon), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AuraCheckbox),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
    });

    testWidgets('uses a neutral outline when unchecked', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: false,
                onChanged: (_) {
                  return;
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      final box = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(AuraCheckbox),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = box.decoration as BoxDecoration?;
      final border = decoration?.border as Border?;
      expect(border?.top.color, AuraTheme.light.colors.outlineVariant);
    });

    testWidgets('uses primary fill when checked', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: true,
                onChanged: (_) {
                  return;
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      final box = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(AuraCheckbox),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = box.decoration as BoxDecoration?;
      expect(decoration?.color, AuraTheme.light.colors.fillFor(.primary));
    });

    testWidgets(
      'calls onChanged with toggled value when activated by keyboard',
      (tester) async {
        bool? selectedValue;

        await tester.pumpWidget(
          AuraThemeScope(
            theme: .light,
            child: MaterialApp(
              home: Scaffold(
                body: AuraCheckbox(
                  value: false,
                  onChanged: (value) => selectedValue = value,
                ),
              ),
              theme: .new(),
            ),
          ),
        );

        expect(await tester.sendKeyEvent(.tab), isTrue);
        await tester.pump();
        expect(await tester.sendKeyEvent(.space), isTrue);
        expect(await tester.pumpAndSettle(), greaterThanOrEqualTo(1));

        expect(selectedValue, isTrue);
      },
    );

    testWidgets('does not call onChanged when disabled', (tester) async {
      bool? selectedValue;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckbox(
                value: false,
                onChanged: (value) => selectedValue = value,
                disabled: true,
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.byType(AuraCheckbox));
      final _ = await tester.pumpAndSettle();

      expect(selectedValue, isNull);
    });
  });

  group('AuraCheckboxListTile', () {
    testWidgets('renders title and subtitle', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckboxListTile(
                value: false,
                onChanged: (_) {
                  final _ = Object();
                },
                title: const Text('Optional'),
                subtitle: const Text('Can be omitted'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.text('Optional'), findsOneWidget);
      expect(find.text('Can be omitted'), findsOneWidget);
      expect(find.byType(FocusableActionDetector), findsOneWidget);
    });

    testWidgets('calls onChanged when row is tapped', (tester) async {
      bool? selectedValue;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckboxListTile(
                value: false,
                onChanged: (value) => selectedValue = value,
                title: const Text('Optional'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.byType(AuraCheckboxListTile));
      final _ = await tester.pumpAndSettle();

      expect(selectedValue, isTrue);
    });

    testWidgets('calls onChanged when row is activated by keyboard', (
      tester,
    ) async {
      bool? selectedValue;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraCheckboxListTile(
                value: false,
                onChanged: (value) => selectedValue = value,
                title: const Text('Optional'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(await tester.sendKeyEvent(.tab), isTrue);
      await tester.pump();
      expect(await tester.sendKeyEvent(.enter), isTrue);
      expect(await tester.pumpAndSettle(), greaterThanOrEqualTo(1));

      expect(selectedValue, isTrue);
    });
  });
}
