import 'package:auravibes_ui/src/atoms/aura_interaction_target.dart';
import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('auraTheme falls back to light without a scope', (tester) async {
    var theme = AuraTheme.dark;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          theme = context.auraTheme;

          return const SizedBox.shrink();
        },
      ),
    );

    expect(theme, same(AuraTheme.light));
  });

  testWidgets('scope provides theme and rebuilds dependents', (tester) async {
    final firstTheme = AuraTheme.light;
    final secondTheme = AuraTheme.dark;
    var builds = 0;
    var observedTheme = firstTheme;

    final child = Builder(
      builder: (context) {
        builds++;
        observedTheme = context.auraTheme;

        return const SizedBox.shrink();
      },
    );
    Widget buildApp(AuraTheme theme) =>
        AuraThemeScope(theme: theme, child: child);

    await tester.pumpWidget(buildApp(firstTheme));
    expect(observedTheme, same(firstTheme));
    expect(builds, 1);

    await tester.pumpWidget(buildApp(firstTheme));
    expect(builds, 1);

    await tester.pumpWidget(buildApp(secondTheme));
    expect(observedTheme, same(secondTheme));
    expect(builds, 2);
  });

  testWidgets('interaction targets update with the inherited theme', (
    tester,
  ) async {
    const iconButtonKey = ValueKey('icon-button-target');
    const linkKey = ValueKey('link-target');
    const child = MaterialApp(
      home: Scaffold(
        body: Row(
          mainAxisSize: .min,
          children: [
            AuraIconButton(
              icon: Icons.close,
              onPressed: _noop,
              key: iconButtonKey,
            ),
            AuraLink(label: 'Open', onPressed: _noop, key: linkKey),
            AuraRating(value: 0, onChanged: null),
          ],
        ),
      ),
    );
    // The slot around the star, not the star itself, follows the theme.
    final ratingStarFinder = find
        .descendant(
          of: find.byType(AuraRating),
          matching: find.byType(AuraInteractionTarget),
        )
        .first;

    Widget buildApp(double minimumTargetSize) => AuraThemeScope(
      theme: AuraTheme.light.copyWith(
        interactionSizes: .new(minimumTargetSize: minimumTargetSize),
      ),
      child: child,
    );

    await tester.pumpWidget(buildApp(48));
    expect(tester.getSize(find.byKey(iconButtonKey)), const Size(48, 48));
    expect(tester.getSize(find.byKey(linkKey)).height, 48);
    expect(tester.getSize(ratingStarFinder), const Size(48, 48));

    await tester.pumpWidget(buildApp(64));
    expect(tester.getSize(find.byKey(iconButtonKey)), const Size(64, 64));
    expect(tester.getSize(find.byKey(linkKey)).height, 64);
    expect(tester.getSize(ratingStarFinder), const Size(64, 64));
  });
}

void _noop() => throw StateError('Unexpected interaction');
