import 'dart:ui' as ui;

import 'package:auravibes_ui/src/molecules/aura_radio_option.dart';
import 'package:auravibes_ui/src/organisms/aura_radio_group.dart';
import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:auravibes_ui/src/tokens/design_tokens.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuraRadioGroup', () {
    testWidgets('announces visible option names when labels are omitted', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: AuraRadioGroup<String>(
            value: 'first',
            onChanged: (value) => selected = value,
            options: const [
              AuraRadioOption(value: 'first', label: Text('First option')),
              AuraRadioOption(value: 'second', label: Text('Second option')),
            ],
          ),
        ),
      );
      final first = tester.getSemantics(find.bySemanticsLabel('First option'));
      expect(first.flagsCollection.isChecked, ui.CheckedState.isTrue);
      final second = tester.getSemantics(
        find.bySemanticsLabel('Second option'),
      );
      expect(second.getSemanticsData().hasAction(.tap), isTrue);
      await tester.tap(find.text('Second option'));
      expect(selected, 'second');
      semantics.dispose();
    });

    testWidgets('renders all options', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: null,
                onChanged: (_) {
                  final _ = Object();
                },
                options: const [
                  AuraRadioOption(value: 'option1', label: Text('Option 1')),
                  AuraRadioOption(value: 'option2', label: Text('Option 2')),
                  AuraRadioOption(value: 'option3', label: Text('Option 3')),
                ],
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.text('Option 1'), findsOneWidget);
      expect(find.text('Option 2'), findsOneWidget);
      expect(find.text('Option 3'), findsOneWidget);
      expect(find.byType(AuraRadio<String>), findsNWidgets(3));
    });

    testWidgets('renders nothing when options is empty', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: null,
                onChanged: (_) {
                  final _ = Object();
                },
                options: const [],
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.byType(AuraRadio<String>), findsNothing);
    });

    testWidgets('shows correct selection', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: 'option2',
                onChanged: (_) {
                  final _ = Object();
                },
                options: const [
                  AuraRadioOption(value: 'option1', label: Text('Option 1')),
                  AuraRadioOption(value: 'option2', label: Text('Option 2')),
                ],
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      // Verify both radios exist and groupValue is correct.
      final radios = tester.widgetList<AuraRadio<String>>(
        find.byType(AuraRadio<String>),
      );
      expect(radios.length, 2);

      // All radios should have the same groupValue.
      for (final radio in radios) {
        expect(radio.groupValue, 'option2');
      }
    });

    testWidgets('calls onChanged when option is tapped', (tester) async {
      String? selectedValue;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: null,
                onChanged: (value) => selectedValue = value,
                options: const [
                  AuraRadioOption(value: 'option1', label: Text('Option 1')),
                ],
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.byType(AuraRadio<String>));
      final _ = await tester.pumpAndSettle();

      expect(selectedValue, 'option1');
    });

    testWidgets('renders with label', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: null,
                onChanged: (_) {
                  final _ = Object();
                },
                options: const [
                  AuraRadioOption(value: 'option1', label: Text('Option 1')),
                ],
                label: const Text('Select an option'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.text('Select an option'), findsOneWidget);
    });

    testWidgets('renders options with subtitles', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: null,
                onChanged: (_) {
                  final _ = Object();
                },
                options: const [
                  AuraRadioOption(
                    value: 'option1',
                    label: Text('Option 1'),
                    subtitle: Text('Subtitle 1'),
                  ),
                ],
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.text('Option 1'), findsOneWidget);
      expect(find.text('Subtitle 1'), findsOneWidget);
    });

    testWidgets('renders horizontal layout', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 800,
                child: AuraRadioGroup<String>(
                  value: null,
                  onChanged: (_) {
                    final _ = Object();
                  },
                  options: const [
                    AuraRadioOption(value: 'option1', label: Text('Option 1')),
                    AuraRadioOption(value: 'option2', label: Text('Option 2')),
                  ],
                  direction: .horizontal,
                ),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.byType(Wrap), findsOneWidget);
    });

    testWidgets('applies tint to all radios', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: null,
                onChanged: (_) {
                  final _ = Object();
                },
                options: const [
                  AuraRadioOption(value: 'option1', label: Text('Option 1')),
                ],
                tint: .secondary,
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      final radio = tester.widget<AuraRadio<String>>(
        find.byType(AuraRadio<String>),
      );
      expect(radio.tint, AuraTint.secondary);
    });

    testWidgets('does not call onChanged for disabled option', (tester) async {
      String? selectedValue;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioGroup<String>(
                value: null,
                onChanged: (value) => selectedValue = value,
                options: const [
                  AuraRadioOption(
                    value: 'option1',
                    label: Text('Option 1'),
                    disabled: true,
                  ),
                ],
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.byType(AuraRadio<String>));
      final _ = await tester.pumpAndSettle();

      final radio = tester.widget<AuraRadio<String>>(
        find.byType(AuraRadio<String>),
      );
      expect(radio.disabled, isTrue);
      expect(selectedValue, isNull);
    });
  });

  group('AuraRadioListTile', () {
    testWidgets('does NOT use Material RadioListTile', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioListTile<String>(
                value: 'option1',
                groupValue: null,
                onChanged: (_) {
                  final _ = Object();
                },
                title: const Text('Option 1'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      // The custom implementation should NOT use RadioListTile.
      expect(find.byType(RadioListTile<String>), findsNothing);
      // It SHOULD use the custom AuraRadio widget.
      expect(find.byType(AuraRadio<String>), findsOneWidget);
    });

    testWidgets('renders with title', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioListTile<String>(
                value: 'option1',
                groupValue: null,
                onChanged: (_) {
                  final _ = Object();
                },
                title: const Text('Option 1'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.text('Option 1'), findsOneWidget);
      expect(find.byType(AuraRadio<String>), findsOneWidget);
    });

    testWidgets('renders with subtitle', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioListTile<String>(
                value: 'option1',
                groupValue: null,
                onChanged: (_) {
                  final _ = Object();
                },
                title: const Text('Option 1'),
                subtitle: const Text('Subtitle text'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.text('Option 1'), findsOneWidget);
      expect(find.text('Subtitle text'), findsOneWidget);
    });

    testWidgets('shows as selected when value matches groupValue', (
      tester,
    ) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioListTile<String>(
                value: 'option1',
                groupValue: 'option1',
                onChanged: (_) {
                  final _ = Object();
                },
                title: const Text('Option 1'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      final radio = tester.widget<AuraRadio<String>>(
        find.byType(AuraRadio<String>),
      );
      expect(radio.groupValue, 'option1');
    });

    testWidgets('calls onChanged when tapped', (tester) async {
      String? selectedValue;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioListTile<String>(
                value: 'option1',
                groupValue: null,
                onChanged: (value) => selectedValue = value,
                title: const Text('Option 1'),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      // Tap on the AuraRadio widget inside the AuraRadioListTile.
      await tester.tap(find.byType(AuraRadio<String>));
      final _ = await tester.pumpAndSettle();

      expect(selectedValue, 'option1');
    });

    testWidgets('is disabled when disabled is true', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioListTile<String>(
                value: 'option1',
                groupValue: null,
                onChanged: (_) {
                  final _ = Object();
                },
                title: const Text('Option 1'),
                disabled: true,
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      final radio = tester.widget<AuraRadio<String>>(
        find.byType(AuraRadio<String>),
      );
      expect(radio.disabled, isTrue);
    });

    testWidgets('applies tint', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: Scaffold(
              body: AuraRadioListTile<String>(
                value: 'option1',
                groupValue: 'option1',
                onChanged: (_) {
                  final _ = Object();
                },
                title: const Text('Option 1'),
                tint: .secondary,
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      final radio = tester.widget<AuraRadio<String>>(
        find.byType(AuraRadio<String>),
      );
      expect(radio.tint, AuraTint.secondary);
    });
  });
}
