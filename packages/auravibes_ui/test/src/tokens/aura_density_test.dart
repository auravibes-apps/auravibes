import 'package:auravibes_ui/src/atoms/aura_interaction_target.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:flutter/foundation.dart';
// AuraInput is built on the SDK TextField, so it needs the SDK Material.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Only geometry is under test, so the controls ignore input.
void _noop() => debugPrint('pressed');

void _ignore(int? value) => debugPrint('$value');

const _controls = Portal(
  child: MaterialApp(
    home: Scaffold(
      body: Column(
        crossAxisAlignment: .start,
        children: [
          SizedBox(width: 300, child: AuraInput()),
          SizedBox(
            width: 300,
            child: AuraDropdownSelector<int>(
              options: [AuraDropdownOption(value: 1, child: Text('One'))],
              value: 1,
              onChanged: _ignore,
            ),
          ),
          AuraButton(onPressed: _noop, child: Text('Save')),
          AuraButton(
            onPressed: _noop,
            child: Text('More'),
            variant: .outlined,
            size: .large,
          ),
        ],
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'controls draw one size and reserve the platform tap area',
    (tester) async {
      final tapSize = switch (defaultTargetPlatform) {
        .iOS => 44.0,
        .android => 48.0,
        _ => 32.0,
      };

      await tester.pumpWidget(_controls);

      for (final control in [
        find.byType(AuraInput),
        find.byType(AuraDropdownSelector<int>),
        find.byType(AuraButton).first,
        find.byType(AuraButton).last,
      ]) {
        final target = find.descendant(
          of: control,
          matching: find.byType(AuraInteractionTarget),
        );
        final surface = find.descendant(
          of: target,
          matching: find.byType(ConstrainedBox),
        );
        expect(tester.getSize(surface.first).height, 32);
        expect(tester.getSize(target).height, tapSize);
      }

      // A tap above the drawn button still presses it.
      final button = tester.getRect(find.byType(AuraButton).first);
      final hits = tester.hitTestOnBinding(button.topCenter + const .new(0, 1));
      expect(
        hits.path.map((entry) => entry.target),
        contains(
          tester.renderObject(
            find
                .descendant(
                  of: find.byType(AuraButton).first,
                  matching: find.byType(ConstrainedBox),
                )
                .first,
          ),
        ),
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );
}
