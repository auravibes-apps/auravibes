import 'dart:ui' show CheckedState;

import 'package:auravibes_app/features/markdown/widgets/markdown_preview_field.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/markdown_link_test_helpers.dart';
import '../../../helpers/test_app.dart';

void main() {
  testWidgets('opens confirmed HTTP and HTTPS links from the preview', (
    tester,
  ) async {
    final launchedUrls = <String>[];
    _mockUrlLauncher(tester, (call) async {
      launchedUrls.add((call.arguments as Map)['url'] as String);

      return true;
    });
    final controller = TextEditingController(
      text:
          '[Open HTTP](http://example.com) '
          '[Open HTTPS](https://example.org/path)',
    );
    addTearDown(controller.dispose);

    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: MarkdownPreviewField(
              controller: controller,
              titleKey: LocaleKeys.markdown_editor_preview_label,
              editKey: LocaleKeys.common_edit,
              emptyKey: LocaleKeys.markdown_editor_empty,
              onEdit: () => fail('Unexpected edit'),
            ),
          ),
        ),
      );
    });
    final _ = await tester.pumpAndSettle();

    await tapMarkdownLink(tester, 'Open HTTP');
    final _ = await tester.pumpAndSettle();
    expect(find.textContaining('Host: example.com'), findsOneWidget);
    expect(launchedUrls, isEmpty);
    await tester.tap(find.text('Open link'));
    final _ = await tester.pumpAndSettle();

    await tapMarkdownLink(tester, 'Open HTTPS');
    final _ = await tester.pumpAndSettle();
    expect(find.textContaining('Host: example.org'), findsOneWidget);
    await tester.tap(find.text('Open link'));
    final _ = await tester.pumpAndSettle();

    expect(launchedUrls, ['http://example.com', 'https://example.org/path']);
  });

  testWidgets('rejects unsafe and malformed link destinations', (tester) async {
    var launchCount = 0;
    _mockUrlLauncher(tester, (_) async {
      launchCount++;

      return true;
    });
    final controller = TextEditingController(
      text:
          '[JavaScript](javascript:alert(1)) '
          '[Data](data:text/html,unsafe) '
          '[Mailto](mailto:docs@example.com) '
          '[File](file:///tmp/unsafe) '
          '[Missing authority](https:/missing-authority) '
          '[Missing host](https:///missing-host) '
          '[Deceptive](https://accounts.example@attacker.example/sso)',
    );
    addTearDown(controller.dispose);

    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: MarkdownPreviewField(
              controller: controller,
              titleKey: LocaleKeys.markdown_editor_preview_label,
              editKey: LocaleKeys.common_edit,
              emptyKey: LocaleKeys.markdown_editor_empty,
              onEdit: () => fail('Unexpected edit'),
            ),
          ),
        ),
      );
    });
    final _ = await tester.pumpAndSettle();

    for (final label in [
      'JavaScript',
      'Data',
      'Mailto',
      'File',
      'Missing authority',
      'Missing host',
      'Deceptive',
    ]) {
      await tapMarkdownLink(tester, label);
      final _ = await tester.pumpAndSettle();
      expect(find.byType(AuraConfirmDialog), findsNothing);
    }

    expect(launchCount, 0);
  });

  testWidgets('cancels preview links and shows launch failure feedback', (
    tester,
  ) async {
    const hapticsChannel = MethodChannel('haptic_feedback');
    final setMockMethodCallHandler =
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler;
    setMockMethodCallHandler(hapticsChannel, (_) async => null);
    addTearDown(() => setMockMethodCallHandler(hapticsChannel, null));

    var launchCount = 0;
    _mockUrlLauncher(tester, (_) async {
      launchCount++;

      return false;
    });
    final controller = TextEditingController(
      text: '[Open HTTPS](https://example.org/path)',
    );
    addTearDown(controller.dispose);

    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: MarkdownPreviewField(
              controller: controller,
              titleKey: LocaleKeys.markdown_editor_preview_label,
              editKey: LocaleKeys.common_edit,
              emptyKey: LocaleKeys.markdown_editor_empty,
              onEdit: () => fail('Unexpected edit'),
            ),
          ),
        ),
      );
    });
    final _ = await tester.pumpAndSettle();

    await tapMarkdownLink(tester, 'Open HTTPS');
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    final _ = await tester.pumpAndSettle();
    expect(launchCount, 0);

    await tapMarkdownLink(tester, 'Open HTTPS');
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Open link'));
    final _ = await tester.pumpAndSettle();

    expect(launchCount, 1);
    expect(find.text('Could not open link.'), findsOneWidget);
  });

  testWidgets('confirms reference-style and HTML links', (tester) async {
    final launchedUrls = <String>[];
    _mockUrlLauncher(tester, (call) async {
      launchedUrls.add((call.arguments as Map)['url'] as String);

      return true;
    });
    final controller = TextEditingController(
      text:
          '[Documentation][docs] '
          '<a href="https://example.com/html">HTML link</a>'
          '\n\n[docs]: https://example.org/guide',
    );
    addTearDown(controller.dispose);
    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: MarkdownPreviewField(
              controller: controller,
              titleKey: LocaleKeys.markdown_editor_preview_label,
              editKey: LocaleKeys.common_edit,
              emptyKey: LocaleKeys.markdown_editor_empty,
              onEdit: () => fail('Unexpected edit'),
            ),
          ),
        ),
      );
    });
    final _ = await tester.pumpAndSettle();
    await tapMarkdownLink(tester, 'Documentation');
    final _ = await tester.pumpAndSettle();
    expect(launchedUrls, isEmpty);
    await tester.tap(find.text('Open link'));
    final _ = await tester.pumpAndSettle();
    expect(launchedUrls, ['https://example.org/guide']);
    await tapMarkdownLink(tester, 'HTML link');
    final _ = await tester.pumpAndSettle();
    expect(launchedUrls, ['https://example.org/guide']);
    await tester.tap(find.text('Open link'));
    final _ = await tester.pumpAndSettle();
    expect(launchedUrls, [
      'https://example.org/guide',
      'https://example.com/html',
    ]);
  });

  testWidgets('renders a table as preview content is completed', (
    tester,
  ) async {
    final controller = TextEditingController(text: '| Name | Value |\n| --- |');
    addTearDown(controller.dispose);
    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: MarkdownPreviewField(
              controller: controller,
              titleKey: LocaleKeys.markdown_editor_preview_label,
              editKey: LocaleKeys.common_edit,
              emptyKey: LocaleKeys.markdown_editor_empty,
              onEdit: () => fail('Unexpected edit'),
            ),
          ),
        ),
      );
    });
    final _ = await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    controller.text = '| Name | Value |\n| --- | --- |\n| Alpha | Beta |';
    final _ = await tester.pumpAndSettle();
    final text = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((richText) => richText.text.toPlainText())
        .join(' ');
    expect(text, contains('Alpha'));
    expect(text, contains('Beta'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('preview renders unchecked and checked task items', (
    tester,
  ) async {
    final controller = TextEditingController(
      text: '- [ ] Pending\n- [x] Complete',
    );
    addTearDown(controller.dispose);

    await tester.runAsync(() async {
      await tester.pumpWidget(
        TestableApp(
          child: Scaffold(
            body: MarkdownPreviewField(
              controller: controller,
              titleKey: LocaleKeys.markdown_editor_preview_label,
              editKey: LocaleKeys.common_edit,
              emptyKey: LocaleKeys.markdown_editor_empty,
              onEdit: () => fail('Unexpected edit'),
            ),
          ),
        ),
      );
    });
    final _ = await tester.pumpAndSettle();

    final checkboxes = find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == 'Checkbox',
    );
    expect(checkboxes, findsNWidgets(2));
    expect(
      tester.getSemantics(checkboxes.at(0)).flagsCollection.isChecked,
      CheckedState.isFalse,
    );
    expect(
      tester.getSemantics(checkboxes.at(1)).flagsCollection.isChecked,
      CheckedState.isTrue,
    );
  });
}

void _mockUrlLauncher(
  WidgetTester tester,
  Future<Object?> Function(MethodCall call) handler,
) {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger = tester.binding.defaultBinaryMessenger
    ..setMockMethodCallHandler(channel, handler);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}
