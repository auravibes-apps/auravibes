import 'package:auravibes_ui/src/colors/color_contrast.dart';
import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

double _ratio(Color foreground, Color background) =>
    ColorContrast.wcagContrastRatio(
      .new(Color.alphaBlend(foreground, background).toARGB32()),
      .new(background.toARGB32()),
    );

Iterable<({AuraBrightness brightness, double hue, AuraColorScheme colors})>
_schemes() sync* {
  for (final brightness in AuraBrightness.values) {
    for (var hue = 0.0; hue <= 360; hue++) {
      yield (
        brightness: brightness,
        hue: hue,
        colors: AuraComputedColorScheme(
          primaryHue: hue,
          brightness: brightness,
        ),
      );
    }
  }
}

class const _TestApp(
  final AuraBrightness brightness, {
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraThemeScope(
    theme: (brightness == .light ? AuraTheme.light : AuraTheme.dark).copyWith(
      colors: AuraComputedColorScheme(primaryHue: 146, brightness: brightness),
    ),
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  test('muted text is dimmer than body text and stays readable', () {
    for (final (:brightness, :hue, :colors) in _schemes()) {
      final reason = '${brightness.name}, h=$hue';
      expect(
        _ratio(colors.onSurface, colors.onSurfaceVariant),
        greaterThanOrEqualTo(1.4),
        reason: reason,
      );
      for (final base in [
        colors.background,
        colors.surface,
        colors.surfaceVariant,
      ]) {
        expect(
          _ratio(colors.onSurfaceVariant, base),
          greaterThanOrEqualTo(4.5),
          reason: reason,
        );
      }
    }
  });

  test('tinted text is readable on its own 12% fill', () {
    for (final (:brightness, :hue, :colors) in _schemes()) {
      for (final tint in AuraTint.values) {
        final color = colors.colorFor(tint);
        for (final base in [colors.background, colors.surface]) {
          expect(
            _ratio(color, .alphaBlend(color.withValues(alpha: 0.12), base)),
            greaterThanOrEqualTo(4.5),
            reason: '${brightness.name}, h=$hue, ${tint.name}',
          );
        }
      }
    }
  });

  for (final brightness in AuraBrightness.values) {
    testWidgets('${brightness.name} placeholder is readable', (tester) async {
      await tester.pumpWidget(
        _TestApp(brightness, child: const AuraInput(placeholder: Text('Hint'))),
      );
      final context = tester.element(find.text('Hint'));
      final hint = tester
          .renderObject<RenderParagraph>(find.text('Hint'))
          .text
          .style
          ?.color;
      final colors = context.auraColors;
      for (final base in [
        colors.background,
        colors.surface,
        colors.surfaceVariant,
      ]) {
        expect(_ratio(hint ?? base, base), greaterThanOrEqualTo(4.5));
      }
    });

    testWidgets('${brightness.name} selection has a non-text indicator', (
      tester,
    ) async {
      await tester.pumpWidget(
        _TestApp(
          brightness,
          child: Row(
            children: [
              AuraSidebar(
                navigationItems: const [
                  AuraNavigationData(
                    icon: Icon(Icons.home),
                    label: Text('Home'),
                  ),
                  AuraNavigationData(
                    icon: Icon(Icons.settings),
                    label: Text('Settings'),
                  ),
                ],
                onNavigationTap: (_) => fail('test must not tap sidebar'),
              ),
              const Expanded(
                child: Column(
                  children: [
                    AuraTile(child: Text('Current'), variant: .selected),
                    AuraTile(child: Text('Other'), variant: .ghost),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      final colors = tester.element(find.text('Current')).auraColors;
      final surface = find.byWidgetPredicate(
        (widget) => widget is AuraTile || widget is AuraPressable,
      );
      Color? indicator(String label) {
        final boxes = tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.ancestor(of: find.text(label), matching: surface).first,
            matching: find.byType(DecoratedBox),
          ),
        );
        for (final box in boxes) {
          final decoration = box.decoration;
          if (decoration is! BoxDecoration) continue;
          if (decoration.border case BorderDirectional(:final start)
              when start.width >= 3) {
            return start.color;
          }
        }

        return null;
      }

      for (final label in ['Home', 'Current']) {
        final color = indicator(label) ?? fail('$label has no indicator');
        for (final base in [colors.background, colors.surface]) {
          expect(_ratio(color, base), greaterThanOrEqualTo(3));
        }
      }
      expect(indicator('Settings'), isNull);
      expect(indicator('Other'), isNull);
    });

    testWidgets('${brightness.name} icon button shows a keyboard focus ring', (
      tester,
    ) async {
      await tester.pumpWidget(
        _TestApp(
          brightness,
          child: AuraIconButton(
            icon: Icons.add,
            onPressed: () => fail('test must not press the button'),
          ),
        ),
      );
      OutlinedBorder? shape() =>
          tester
                  .widget<Material>(
                    find.descendant(
                      of: find.byType(IconButton),
                      matching: find.byType(Material),
                    ),
                  )
                  .shape
              as OutlinedBorder?;
      final size = tester.getSize(find.byType(AuraIconButton));
      expect(shape()?.side, BorderSide.none);

      final _ = await tester.sendKeyEvent(.tab);
      final _ = await tester.pumpAndSettle();

      final side = shape()?.side ?? BorderSide.none;
      final colors = tester.element(find.byType(AuraIconButton)).auraColors;
      expect(side.width, 2);
      expect(_ratio(side.color, colors.background), greaterThanOrEqualTo(3));
      expect(_ratio(side.color, colors.surface), greaterThanOrEqualTo(3));
      expect(tester.getSize(find.byType(AuraIconButton)), size);
    });
  }
}
