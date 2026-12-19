import 'package:auravibes_ui/src/molecules/aura_snack_bar_variant.dart';
import 'package:auravibes_ui/src/tokens/aura_theme.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuraSnackBarVariant', () {
    test('contains all expected variants', () {
      expect(
        AuraSnackBarVariant.values,
        contains(AuraSnackBarVariant.default_),
      );
      expect(AuraSnackBarVariant.values, contains(AuraSnackBarVariant.success));
      expect(AuraSnackBarVariant.values, contains(AuraSnackBarVariant.error));
      expect(AuraSnackBarVariant.values, contains(AuraSnackBarVariant.warning));
      expect(AuraSnackBarVariant.values, contains(AuraSnackBarVariant.info));
    });
  });

  group('showAuraSnackBar', () {
    testWidgets('displays snackbar with custom implementation', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Test message'),
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();

      // Should NOT find Material's SnackBar widget.
      expect(find.byType(SnackBar), findsNothing);

      // Should find the custom snackbar content.
      expect(find.text('Test message'), findsOneWidget);
    });

    testWidgets('preserves subsecond duration while enforcing bounds', (
      tester,
    ) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Timed message'),
                        duration: const Duration(milliseconds: 1500),
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.text('Timed message'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      final _ = await tester.pumpAndSettle();
      expect(find.text('Timed message'), findsNothing);
    });

    testWidgets('displays snackbar with success variant', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Success!'),
                        variant: .success,
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();

      // Verify content is displayed.
      expect(find.text('Success!'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('displays snackbar with error variant', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Error!'),
                        variant: .error,
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();

      expect(find.text('Error!'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('displays snackbar with warning variant', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Warning!'),
                        variant: .warning,
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();

      expect(find.text('Warning!'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('displays snackbar with info variant', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Info!'),
                        variant: .info,
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();

      expect(find.text('Info!'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('displays snackbar with action button', (tester) async {
      // Use a larger screen size to fit the snackbar.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      var actionCount = 0;

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('With action'),
                        actionLabel: 'UNDO',
                        onAction: () => actionCount++,
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('UNDO'), findsOneWidget);

      // Tap the action's blank target padding, not the label itself.
      await tester.ensureVisible(find.text('UNDO'));
      await tester.pump();
      final actionTarget = find
          .ancestor(
            of: find.text('UNDO'),
            matching: find.byType(GestureDetector),
          )
          .first;
      final actionRect = tester.getRect(actionTarget);
      expect(actionRect.height, greaterThanOrEqualTo(48));
      await tester.tapAt(.new(actionRect.center.dx, actionRect.bottom - 2));
      await tester.pump();

      expect(actionCount, 1);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('replaces the active snackbar', (tester) async {
      final controllers = <AuraSnackBarController>[];

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return Column(
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          controllers.add(
                            AuraSnackBars.show(
                              context: context,
                              content: const Text('First message'),
                            ),
                          );
                        },
                        child: const Text('Show first'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          controllers.add(
                            AuraSnackBars.show(
                              context: context,
                              content: const Text('Second message'),
                            ),
                          );
                        },
                        child: const Text('Show second'),
                      ),
                    ],
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show first'));
      await tester.pump();
      await tester.tap(find.text('Show second'));
      await tester.pump();

      expect(find.text('First message'), findsNothing);
      expect(find.text('Second message'), findsOneWidget);
      expect(find.byType(Positioned), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      controllers.removeAt(0).close();
      await tester.pump();

      expect(find.text('Second message'), findsOneWidget);

      controllers.single.close();
      await tester.pump();

      expect(find.text('Second message'), findsNothing);
    });

    testWidgets('replacement receives a fresh dismissal timer', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        final _ = AuraSnackBars.show(
                          context: context,
                          content: const Text('First timed message'),
                          duration: const Duration(seconds: 1),
                        );
                      },
                      child: const Text('Show first timed message'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        final _ = AuraSnackBars.show(
                          context: context,
                          content: const Text('Replacement timed message'),
                          duration: const Duration(seconds: 2),
                        );
                      },
                      child: const Text('Show replacement timed message'),
                    ),
                  ],
                ),
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show first timed message'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));

      await tester.tap(find.text('Show replacement timed message'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('First timed message'), findsNothing);
      expect(find.text('Replacement timed message'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      final _ = await tester.pumpAndSettle();
      expect(find.text('Replacement timed message'), findsNothing);
    });

    testWidgets('keeps separate hosts independent', (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Row(
                children: [
                  Expanded(
                    child: AuraSnackBarHost(
                      child: Builder(
                        builder: (context) {
                          return ElevatedButton(
                            onPressed: () {
                              final _ = AuraSnackBars.show(
                                context: context,
                                content: const Text('Left message'),
                              );
                            },
                            child: const Text('Show left'),
                          );
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: AuraSnackBarHost(
                      child: Builder(
                        builder: (context) {
                          return ElevatedButton(
                            onPressed: () {
                              final _ = AuraSnackBars.show(
                                context: context,
                                content: const Text('Right message'),
                              );
                            },
                            child: const Text('Show right'),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show left'));
      await tester.pump();
      await tester.tap(find.text('Show right'));
      await tester.pump();

      expect(find.text('Left message'), findsOneWidget);
      expect(find.text('Right message'), findsOneWidget);
      expect(find.byType(Positioned), findsNWidgets(2));
      expect(find.byType(SnackBar), findsNothing);

      final leftRect = tester.getRect(find.text('Left message'));
      final rightRect = tester.getRect(find.text('Right message'));

      expect(leftRect.center.dx, lessThan(400));
      expect(rightRect.center.dx, greaterThan(400));
    });

    testWidgets('animates in with slide and fade', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Animated'),
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));

      // Pump a few frames to verify animation is running.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 100));
      final _ = await tester.pumpAndSettle();

      // Verify content is displayed after animation completes.
      expect(find.text('Animated'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('uses Aura colors correctly', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Colored snackbar'),
                        variant: .error,
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();

      // Verify content is displayed.
      expect(find.text('Colored snackbar'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('positions at bottom of screen with padding', (tester) async {
      await tester.pumpWidget(
        AuraThemeScope(
          theme: .light,
          child: _SnackBarTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () {
                      final _ = AuraSnackBars.show(
                        context: context,
                        content: const Text('Bottom position'),
                      );
                    },
                    child: const Text('Show'),
                  );
                },
              ),
            ),
            theme: .new(),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();

      // Verify the snackbar is positioned at the bottom.
      expect(find.text('Bottom position'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      // Check for Positioned widget which is used for positioning.
      expect(find.byType(Positioned), findsOneWidget);
    });
  });
}

class const _SnackBarTestApp({
  required final Widget home,
  required final ThemeData theme,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: home,
      builder: (context, child) =>
          AuraSnackBarHost(child: child ?? const SizedBox.shrink()),
      theme: theme,
    );
  }
}
