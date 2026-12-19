import 'package:auravibes_ui/ui.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuraScreen', () {
    testWidgets('renders default standard screen child', (tester) async {
      const childText = 'Screen Content';

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: const AuraScreen(child: Text(childText)),
            theme: .new(),
          ),
        ),
      );

      expect(find.text(childText), findsOneWidget);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AuraTheme.light.colors.background);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('renders explicit standard screen with padding', (
      tester,
    ) async {
      const padding = AuraEdgeInsetsGeometry.medium;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: const AuraScreen(child: SizedBox(), padding: padding),
            theme: .new(),
          ),
        ),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AuraTheme.light.colors.background);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(AuraPadding), findsOneWidget);
    });

    testWidgets('renders the legacy aurora variant without a glow', (
      tester,
    ) async {
      for (final theme in [AuraTheme.light, AuraTheme.dark]) {
        await tester.pumpWidget(
          AuraThemeScope(
            theme: theme,
            child: MaterialApp(
              home: const AuraScreen(child: SizedBox(), variant: .aurora),
              theme: .new(),
            ),
          ),
        );

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, theme.colors.background);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(
          tester.widgetList<Container>(find.byType(Container)).where((widget) {
            final decoration = widget.decoration;

            return decoration is BoxDecoration && decoration.gradient != null;
          }),
          isEmpty,
        );
      }
    });

    testWidgets('renders AppBar properties and body layout', (tester) async {
      final bodyKey = UniqueKey();
      const leadingWidth = 96.0;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: MaterialApp(
            home: AuraScreen(
              child: SizedBox(key: bodyKey, height: 20),
              appBar: const AuraAppBar(
                title: Text('My Screen'),
                leading: Text('Back Button'),
                leadingWidth: leadingWidth,
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      expect(find.text('My Screen'), findsOneWidget);
      expect(find.text('Back Button'), findsOneWidget);
      expect(find.byType(AuraAppBar), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);

      final title = tester.widget<AuraText>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(AuraText),
        ),
      );
      expect(title.style, AuraTextStyle.heading5);

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.leadingWidth, leadingWidth);

      final appBarBottom = tester.getBottomRight(find.byType(AppBar)).dy;
      final bodyTop = tester.getTopLeft(find.byKey(bodyKey)).dy;
      expect(bodyTop, closeTo(appBarBottom, 0.01));
    });

    testWidgets('sets status bar contrast for the active theme', (
      tester,
    ) async {
      for (final brightness in <Brightness>[.light, .dark]) {
        await tester.pumpWidget(
          AuraThemeScope(
            theme: brightness == Brightness.light
                ? AuraTheme.light
                : AuraTheme.dark,
            child: MaterialApp(
              home: Theme(
                data: .new(brightness: brightness),
                child: const AuraScreen(
                  child: SizedBox(),
                  appBar: AuraAppBar(),
                ),
              ),
            ),
          ),
        );

        final style = tester
            .widget<AppBar>(find.byType(AppBar))
            .systemOverlayStyle;
        expect(
          style?.statusBarBrightness,
          brightness == Brightness.dark ? Brightness.dark : Brightness.light,
        );
        expect(
          style?.statusBarIconBrightness,
          brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        );
      }
    });
  });
}
