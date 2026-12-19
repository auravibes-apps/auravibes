import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/widgets/aura_app_bar_with_drawer.dart';
import 'package:auravibes_app/widgets/responsive_sliding_drawer_controller.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final _ = TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('labels navigation toggle in English and Spanish', (
    tester,
  ) async {
    for (final locale in const [Locale('en'), Locale('es')]) {
      await _pumpLocalizedMenu(tester, locale);
      final label = LocaleKeys.navigation_drawer_toggle_tooltip.tr();
      final semantics = tester.ensureSemantics();
      try {
        final menu = find.byIcon(Icons.menu);
        final selector = find.bySemanticsIdentifier('app_drawer_menu');
        expect(
          find.byKey(const ValueKey<String>('app_drawer_menu')),
          findsOneWidget,
        );
        expect(selector, findsOneWidget);
        expect(find.byTooltip(label), findsOneWidget);
        expect(tester.getSemantics(menu).label, label);
      } finally {
        semantics.dispose();
      }
    }
  });

  testWidgets('renders app bar with menu icon', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            appBar: AuraAppBarWithDrawer(title: Text('Test AppBar')),
          ),
          theme: .new(),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalMaterialLocalizations.delegate,
            // Keep legacy UI localization; ponytail: Remove after UI migration.
            // ignore: deprecated_member_use
            legacy.GlobalMaterialLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
        ),
      ),
    );

    expect(find.byType(AuraAppBarWithDrawer), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsOneWidget);
  });

  testWidgets('renders with title', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            appBar: AuraAppBarWithDrawer(title: Text('Test Title')),
          ),
          theme: .new(),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalMaterialLocalizations.delegate,
            // Keep legacy UI localization; ponytail: Remove after UI migration.
            // ignore: deprecated_member_use
            legacy.GlobalMaterialLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
        ),
      ),
    );

    expect(find.text('Test Title'), findsOneWidget);
  });

  testWidgets('renders with actions', (tester) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            appBar: AuraAppBarWithDrawer(
              title: Text('Test AppBar'),
              actions: [Icon(Icons.settings)],
            ),
          ),
          theme: .new(),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalMaterialLocalizations.delegate,
            // Keep legacy UI localization; ponytail: Remove after UI migration.
            // ignore: deprecated_member_use
            legacy.GlobalMaterialLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
        ),
      ),
    );

    expect(find.byIcon(Icons.settings), findsOneWidget);
  });

  testWidgets('keeps menu access beside an explicit leading action', (
    tester,
  ) async {
    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: const Scaffold(
            appBar: AuraAppBarWithDrawer(
              title: Text('Test AppBar'),
              leading: AuraIconButton(icon: Icons.arrow_back),
            ),
          ),
          theme: .new(),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalMaterialLocalizations.delegate,
            // Keep legacy UI localization; ponytail: Remove after UI migration.
            // ignore: deprecated_member_use
            legacy.GlobalMaterialLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
        ),
      ),
    );

    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == 'AppBar',
      ),
      findsOneWidget,
    );
  });

  testWidgets('adds back access for a nested route', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/parent',
          pageBuilder: (_, state) => NoTransitionPage(
            child: const Scaffold(body: Text('Parent')),
            key: state.pageKey,
          ),
          routes: [
            GoRoute(
              path: 'child',
              pageBuilder: (_, state) => NoTransitionPage(
                child: const Scaffold(
                  appBar: AuraAppBarWithDrawer(title: Text('Child')),
                ),
                key: state.pageKey,
              ),
            ),
          ],
        ),
      ],
      initialLocation: '/parent/child',
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp.router(
          routerConfig: router,
          theme: .new(),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalMaterialLocalizations.delegate,
            // Keep legacy UI localization; ponytail: Remove after UI migration.
            // ignore: deprecated_member_use
            legacy.GlobalMaterialLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
        ),
      ),
    );
    final _ = await tester.pumpAndSettle();

    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    final _ = await tester.pumpAndSettle();
    expect(find.text('Parent'), findsOneWidget);
  });

  testWidgets('preferredSize includes bottom height', (tester) {
    const bar = AuraAppBarWithDrawer(
      title: Text('Test AppBar'),
      bottom: PreferredSize(
        preferredSize: .fromHeight(48),
        child: SizedBox.shrink(),
      ),
    );

    expect(
      bar.preferredSize,
      equals(const Size.fromHeight(kToolbarHeight + 48)),
    );

    return Future<void>.value();
  });

  testWidgets('preferredSize without bottom is kToolbarHeight', (tester) {
    const bar = AuraAppBarWithDrawer(title: Text('Test AppBar'));

    expect(bar.preferredSize, equals(const Size.fromHeight(kToolbarHeight)));

    return Future<void>.value();
  });

  testWidgets('toggle drawer when controller available', (tester) async {
    final controller = ResponsiveSlidingDrawerController();

    await tester.pumpWidget(
      AuraThemeScope(
        theme: .light,
        child: MaterialApp(
          home: ResponsiveSlidingDrawerProvider(
            controller: controller,
            child: const Scaffold(
              appBar: AuraAppBarWithDrawer(title: Text('Test AppBar')),
            ),
          ),
          theme: .new(),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalMaterialLocalizations.delegate,
            // Keep legacy UI localization; ponytail: Remove after UI migration.
            // ignore: deprecated_member_use
            legacy.GlobalMaterialLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pump();

    expect(find.byType(AuraAppBarWithDrawer), findsOneWidget);
  });
}

Future<void> _pumpLocalizedMenu(WidgetTester tester, Locale locale) async {
  await tester.runAsync(() async {
    expect(await rootBundle.loadString('assets/i18n/en.json'), isNotEmpty);
    await tester.pumpWidget(
      EasyLocalization(
        child: Builder(
          builder: (context) => AuraThemeScope(
            theme: .light,
            child: MaterialApp(
              home: const Scaffold(
                appBar: AuraAppBarWithDrawer(title: Text('Chat')),
              ),
              theme: .new(),
              locale: context.locale,
              localizationsDelegates: [
                ...GlobalMaterialLocalizations.delegates,
                // Legacy UI needs this; ponytail: Remove after UI migration.
                // ignore: deprecated_member_use
                legacy.GlobalMaterialLocalizations.delegate,
                ...context.localizationDelegates,
              ],
              supportedLocales: context.supportedLocales,
            ),
          ),
        ),
        supportedLocales: const [Locale('en'), Locale('es')],
        path: 'assets/i18n',
        fallbackLocale: const Locale('en'),
        startLocale: locale,
        useOnlyLangCode: true,
        useFallbackTranslations: true,
      ),
    );
  });
  final _ = await tester.pumpAndSettle();
}
