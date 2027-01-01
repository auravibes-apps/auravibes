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
    'single-line controls share the platform control height',
    (tester) async {
      final height = switch (defaultTargetPlatform) {
        .iOS => 44.0,
        .android => 48.0,
        _ => 32.0,
      };

      await tester.pumpWidget(_controls);

      double surfaceHeight(Finder control) => tester
          .getSize(
            find.descendant(of: control, matching: find.byType(AuraPressable)),
          )
          .height;

      // The field itself fills the control, so its padding is tappable.
      // Touch adds the border outside the field; desktop keeps it inside.
      final isTouch = height > 32;
      expect(
        tester.getSize(find.byType(TextField)).height,
        isTouch ? height : height - 2,
      );
      expect(
        surfaceHeight(find.byType(AuraInput)),
        isTouch ? height + 2 : height,
      );
      expect(surfaceHeight(find.byType(AuraDropdownSelector<int>)), height);
      expect(surfaceHeight(find.byType(AuraButton).first), height);
      expect(surfaceHeight(find.byType(AuraButton).last), height);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );
}
