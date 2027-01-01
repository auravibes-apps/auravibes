import 'package:auravibes_app/features/settings/notifiers/accent_hue.dart';
import 'package:auravibes_app/features/settings/notifiers/app_theme.dart';
import 'package:auravibes_app/flavor.dart';
import 'package:auravibes_app/main.dart' as app;
import 'package:auravibes_app/providers/router_providers.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Aura theme transition reaches dark target without restarting', (
    tester,
  ) async {
    AppFlavorConfig.instance.setAppFlavor(.dev);
    AuraTheme? observedTheme;
    ThemeData? observedMaterialTheme;
    TextSelectionThemeData? observedSelectionTheme;
    PageTransitionsTheme? observedPageTransitionsTheme;
    final themeNotifier = _TestThemeNotifier();
    final container = ProviderContainer(
      overrides: [
        themeProvider.overrideWith(() => themeNotifier),
        accentHueProvider.overrideWith(_TestAccentHueNotifier.new),
        routerProvider.overrideWith(
          (ref) => GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => AuraSdkMaterialSurface(
                  child: Column(
                    children: [
                      Builder(
                        builder: (context) {
                          observedTheme = context.auraTheme;
                          final materialTheme = Theme.of(context);
                          observedMaterialTheme = materialTheme;
                          observedSelectionTheme =
                              materialTheme.textSelectionTheme;
                          observedPageTransitionsTheme =
                              materialTheme.pageTransitionsTheme;

                          return const SizedBox.shrink();
                        },
                      ),
                      SizedBox(
                        height: 100,
                        child: ListView(
                          children: const [SizedBox(height: 300)],
                        ),
                      ),
                      SizedBox(
                        height: 100,
                        child: ListView(
                          scrollDirection: .horizontal,
                          children: const [SizedBox(width: 1200)],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final _ = await tester.runAsync(
      () => tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: EasyLocalization(
            child: const app.MyApp(),
            supportedLocales: const [Locale('en')],
            path: 'assets/i18n',
            fallbackLocale: const Locale('en'),
            startLocale: const Locale('en'),
            useOnlyLangCode: true,
          ),
        ),
      ),
    );
    final _ = await tester.pumpAndSettle();
    expect(observedTheme?.colors.onSurface, AuraTheme.light.colors.onSurface);
    var systemOverlayStyle = tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .value;
    expect(systemOverlayStyle.statusBarBrightness, Brightness.light);
    expect(systemOverlayStyle.statusBarIconBrightness, Brightness.dark);
    final materialTheme =
        observedMaterialTheme ??
        fail('Expected the route to build with a Material theme.');
    final overlayColor = materialTheme.colorScheme.surfaceContainerHighest;
    final defaultSplashFactory = ThemeData().splashFactory;
    expect(materialTheme.splashFactory, isNot(same(defaultSplashFactory)));
    expect(
      materialTheme.textButtonTheme.style?.splashFactory,
      isNot(same(defaultSplashFactory)),
    );
    expect(
      materialTheme.iconButtonTheme.style?.splashFactory,
      isNot(same(defaultSplashFactory)),
    );
    expect(materialTheme.splashColor, Colors.transparent);
    expect(materialTheme.highlightColor, Colors.transparent);
    expect(materialTheme.hoverColor, Colors.transparent);
    expect(
      materialTheme.floatingActionButtonTheme.splashColor,
      Colors.transparent,
    );
    final textButtonOverlay = materialTheme.textButtonTheme.style?.overlayColor;
    expect(textButtonOverlay?.resolve({WidgetState.focused}), overlayColor);
    expect(
      textButtonOverlay?.resolve({WidgetState.hovered}),
      Colors.transparent,
    );
    expect(
      textButtonOverlay?.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    final iconButtonOverlay = materialTheme.iconButtonTheme.style?.overlayColor;
    expect(iconButtonOverlay?.resolve({WidgetState.focused}), overlayColor);
    expect(
      iconButtonOverlay?.resolve({WidgetState.hovered}),
      Colors.transparent,
    );
    expect(
      iconButtonOverlay?.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    final lightPrimary = observedTheme?.colors.primary;
    expect(observedSelectionTheme?.cursorColor, lightPrimary);
    expect(observedSelectionTheme?.selectionHandleColor, lightPrimary);
    expect(
      observedSelectionTheme?.selectionColor,
      lightPrimary?.withValues(alpha: 0.24),
    );
    final pageBuilders = observedPageTransitionsTheme?.builders;
    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.fuchsia,
    ]) {
      expect(pageBuilders?[platform]?.transitionDuration, Duration.zero);
      expect(pageBuilders?[platform]?.reverseTransitionDuration, Duration.zero);
    }
    if (kIsWeb) {
      expect(
        pageBuilders?[TargetPlatform.android]?.transitionDuration,
        Duration.zero,
      );
      expect(
        pageBuilders?[TargetPlatform.iOS]?.transitionDuration,
        Duration.zero,
      );
    } else {
      final defaultBuilders = const PageTransitionsTheme().builders;
      expect(
        pageBuilders?[TargetPlatform.android]?.runtimeType,
        defaultBuilders[TargetPlatform.android]?.runtimeType,
      );
      expect(
        pageBuilders?[TargetPlatform.iOS]?.runtimeType,
        defaultBuilders[TargetPlatform.iOS]?.runtimeType,
      );
    }

    themeNotifier.setValue(.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      observedTheme?.colors.onSurface,
      AuraComputedColorScheme(
        primaryHue: AccentHue.defaultValue,
        brightness: .dark,
      ).onSurface,
    );
    systemOverlayStyle = tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .value;
    expect(systemOverlayStyle.statusBarBrightness, Brightness.dark);
    expect(systemOverlayStyle.statusBarIconBrightness, Brightness.light);
    final darkPrimary = observedTheme?.colors.primary;
    expect(observedSelectionTheme?.cursorColor, darkPrimary);
    expect(observedSelectionTheme?.selectionHandleColor, darkPrimary);
    expect(
      observedSelectionTheme?.selectionColor,
      darkPrimary?.withValues(alpha: 0.24),
    );
    expect(find.byType(AuraSdkMaterialSurface), findsWidgets);
    expect(find.byType(Scrollbar), findsNWidgets(2));
  });

  testWidgets('Material controls show keyboard focus at every accent hue', (
    tester,
  ) async {
    AppFlavorConfig.instance.setAppFlavor(.dev);
    final hueNotifier = _TestAccentHueNotifier();
    final buttonKey = GlobalKey();
    final tileKey = GlobalKey();
    final container = ProviderContainer(
      overrides: [
        themeProvider.overrideWith(_TestThemeNotifier.new),
        accentHueProvider.overrideWith(() => hueNotifier),
        routerProvider.overrideWith(
          (_) => GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Column(
                    children: [
                      for (final key in [buttonKey, null])
                        FilledButton(
                          key: key,
                          onPressed: () => fail('must not press'),
                          child: const Text('Action'),
                        ),
                      ListTile(
                        key: tileKey,
                        title: const Text('Row'),
                        onTap: () => fail('must not tap'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final _ = await tester.runAsync(
      () => tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: EasyLocalization(
            child: const app.MyApp(),
            supportedLocales: const [Locale('en')],
            path: 'assets/i18n',
            fallbackLocale: const Locale('en'),
            startLocale: const Locale('en'),
            useOnlyLangCode: true,
          ),
        ),
      ),
    );
    final _ = await tester.pumpAndSettle();

    BorderSide buttonSide() {
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byKey(buttonKey),
          matching: find.byType(Material),
        ),
      );

      return (material.shape as OutlinedBorder?)?.side ?? .none;
    }

    final buttonSize = tester.getSize(find.byKey(buttonKey));
    expect(buttonSide(), BorderSide.none);
    final _ = await tester.sendKeyEvent(.tab);
    final _ = await tester.pumpAndSettle();
    final primary = Theme.of(tester.element(find.byKey(buttonKey)))
        .colorScheme
        .primary;
    expect(buttonSide().color, primary);
    expect(buttonSide().width, 2);
    expect(tester.getSize(find.byKey(buttonKey)), buttonSize);

    for (var hue = 0.0; hue <= 360; hue += 5) {
      hueNotifier.setValue(hue);
      await tester.pump();
      final materialApp = tester.widget<MaterialApp>(
        find.byWidgetPredicate((widget) => widget is MaterialApp),
      );
      for (final theme in [materialApp.theme, materialApp.darkTheme]) {
        if (theme == null) fail('Expected light and dark Material themes.');
        final colors = theme.colorScheme;
        final reason = '${theme.brightness.name}, h=$hue';
        for (final base in [theme.scaffoldBackgroundColor, colors.surface]) {
          expect(
            _contrast(theme.focusColor, base),
            greaterThanOrEqualTo(3),
            reason: reason,
          );
          expect(
            _contrast(colors.primary, base),
            greaterThanOrEqualTo(3),
            reason: reason,
          );
        }
        expect(
          _contrast(colors.onSurface, theme.focusColor),
          greaterThanOrEqualTo(4.5),
          reason: reason,
        );
      }
    }
    final _ = await tester.pumpAndSettle();

    final _ = await tester.sendKeyEvent(.tab);
    final _ = await tester.sendKeyEvent(.tab);
    final _ = await tester.pumpAndSettle();
    final tile = tester.getRect(find.byKey(tileKey));
    final focusColor = Theme.of(tester.element(find.byKey(tileKey))).focusColor;
    final ink = Material.of(tester.element(find.text('Row'))) as RenderObject;
    expect(
      ink,
      paints
        ..clipPath(
          pathMatcher: isPathThat(
            includes: [tile.topLeft + const Offset(1, 1)],
            excludes: [tile.center],
          ),
        )
        ..rect(color: focusColor),
    );
  });

  testWidgets('legacy app bar receives localized back navigation', (
    tester,
  ) async {
    AppFlavorConfig.instance.setAppFlavor(.dev);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
        GoRoute(
          path: '/details',
          builder: (_, _) =>
              const Scaffold(appBar: AuraAppBar(title: Text('Details'))),
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        themeProvider.overrideWith(_TestThemeNotifier.new),
        accentHueProvider.overrideWith(_TestAccentHueNotifier.new),
        routerProvider.overrideWith((_) => router),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(router.dispose);
    final _ = await tester.runAsync(
      () => tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: EasyLocalization(
            child: const app.MyApp(),
            supportedLocales: const [Locale('en')],
            path: 'assets/i18n',
            fallbackLocale: const Locale('en'),
            startLocale: const Locale('en'),
            useOnlyLangCode: true,
          ),
        ),
      ),
    );
    final _ = await tester.pumpAndSettle();
    final _ = router.push<void>('/details');
    final _ = await tester.pumpAndSettle();

    expect(find.byType(AuraAppBar), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _TestThemeNotifier extends ThemeNotifier {
  @override
  Future<AppTheme> build() async => AppTheme.light;

  void setValue(AppTheme theme) => state = .data(theme);
}

class _TestAccentHueNotifier extends AccentHueNotifier {
  @override
  Future<double> build() async => AccentHue.defaultValue;

  void setValue(double hue) => state = .data(hue);
}

double _contrast(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();

  return ((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05);
}
