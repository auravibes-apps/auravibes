import 'package:auravibes_app/widgets/setup_page_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('setup content and action remain reachable above keyboard', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(640, 360)
      ..viewInsets = const FakeViewPadding(bottom: 180);
    addTearDown(tester.view.reset);
    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SetupPageFrame(
            page: SetupPagePresentation(
              key: const ValueKey('setup'),
              heading: const Text('Setup'),
              body: const Column(
                children: [SizedBox(height: 200), TextField()],
              ),
              actions: TextButton(
                onPressed: () => submitted = true,
                child: const Text('Continue'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    expect(submitted, isTrue);
    expect(tester.takeException(), isNull);
  });
}
