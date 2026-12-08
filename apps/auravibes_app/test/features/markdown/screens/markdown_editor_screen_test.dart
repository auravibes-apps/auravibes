import 'dart:ui' as ui;

import 'package:auravibes_app/features/markdown/markdown_editor_launcher.dart';
import 'package:auravibes_app/features/markdown/screens/markdown_editor_screen.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/markdown_link_test_helpers.dart';
import '../../../helpers/test_app.dart';

const _initialMarkdown = 'Saved content';
const _editedMarkdown = 'Unsaved content';

void main() {
  Future<void> renderMarkdownToolbar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const ui.Size(960, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _openMarkdownEditor(
      tester,
      onResult: (_) => fail('Unexpected editor close'),
      initialMarkdown: 'Workspace notes - keep changes small.',
      maxCharacters: 80,
    );
    tester.widget<EditableText>(_markdownEditorInput).focusNode.unfocus();
    final _ = await tester.pumpAndSettle();
    expect(find.text('37 of 80 characters'), findsOneWidget);

    await expectLater(
      find.byType(MarkdownEditorScreen),
      matchesGoldenFile('goldens/markdown_editor.png'),
    );
  }

  testWidgets(
    'renders markdown toolbar and workspace note limit',
    renderMarkdownToolbar,
    tags: ['golden'],
  );

  testWidgets('field context and limits govern Apply', (tester) async {
    await tester.binding.setSurfaceSize(const ui.Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? result;
    await _openMarkdownEditor(
      tester,
      onResult: (value) => result = value,
      initialMarkdown: 'ab',
      maxCharacters: 2,
    );
    expect(find.text('Edit resource description'), findsOneWidget);
    expect(
      find.text('Applies to this draft. Save the resource to finish.'),
      findsOneWidget,
    );
    await tester.enterText(_markdownEditorInput, 'abc');
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    final _ = await tester.pumpAndSettle();
    expect(find.byType(MarkdownEditorScreen), findsOneWidget);
    expect(result, isNull);
    expect(find.text('3 of 2 characters: Limit exceeded'), findsOneWidget);
    final limitFeedbackRect = tester.getRect(
      find.text('3 of 2 characters: Limit exceeded'),
    );
    expect(limitFeedbackRect.left, greaterThanOrEqualTo(0));
    expect(limitFeedbackRect.right, lessThanOrEqualTo(360));
    expect(tester.takeException(), isNull);
    await tester.enterText(_markdownEditorInput, 'ab');
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    final _ = await tester.pumpAndSettle();
    expect(result, 'ab');
    expect(find.byType(MarkdownEditorScreen), findsNothing);
  });

  testWidgets('closing editor does not restore source field focus', (
    tester,
  ) async {
    final focusNode = FocusNode();
    var didReturn = false;
    addTearDown(focusNode.dispose);
    await _openMarkdownEditor(
      tester,
      onResult: (_) => didReturn = true,
      sourceFocusNode: focusNode,
    );

    expect(focusNode.hasFocus, isFalse);
    await tester.tap(find.byIcon(Icons.close));
    final _ = await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isFalse);
    expect(didReturn, isTrue);
  });

  testWidgets('system back asks before discarding Markdown edits', (
    tester,
  ) async {
    String? result;
    var didReturn = false;
    await _openMarkdownEditor(
      tester,
      onResult: (value) {
        result = value;
        didReturn = true;
      },
    );
    await tester.enterText(_markdownEditorInput, _editedMarkdown);
    final _ = await tester.pumpAndSettle();

    final _ = await tester.binding.handlePopRoute();
    final _ = await tester.pumpAndSettle();

    final dialog = find.byType(AuraConfirmDialog);
    expect(dialog, findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    final _ = await tester.pumpAndSettle();
    expect(find.byType(MarkdownEditorScreen), findsOneWidget);
    expect(
      tester.widget<EditableText>(_markdownEditorInput).controller.text,
      _editedMarkdown,
    );

    final _ = await tester.binding.handlePopRoute();
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Discard changes'));
    final _ = await tester.pumpAndSettle();

    expect(find.byType(MarkdownEditorScreen), findsNothing);
    expect(didReturn, isTrue);
    expect(result, isNull);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('dirty downward drag asks before dismissing on $platform', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      try {
        var didReturn = false;
        await _openMarkdownEditor(tester, onResult: (_) => didReturn = true);
        await tester.enterText(_markdownEditorInput, _editedMarkdown);
        final _ = await tester.pumpAndSettle();

        final editorRect = tester.getRect(find.byType(MarkdownEditorScreen));
        final appBarRect = tester.getRect(find.byType(AuraAppBar));
        await tester.flingFrom(
          appBarRect.center,
          .new(0, editorRect.height * 0.4),
          editorRect.height * 4,
        );
        final _ = await tester.pumpAndSettle();

        expect(find.byType(MarkdownEditorScreen), findsOneWidget);
        expect(find.byType(AuraConfirmDialog), findsOneWidget);
        expect(didReturn, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  testWidgets('opens and closes with reduced motion enabled', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var didReturn = false;

    await _openMarkdownEditor(tester, onResult: (_) => didReturn = true);
    expect(find.byType(MarkdownEditorScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    final _ = await tester.pumpAndSettle();

    expect(find.byType(MarkdownEditorScreen), findsNothing);
    expect(didReturn, isTrue);
  });

  testWidgets('passes keyboard inset to the editor route', (tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    var didReturn = false;

    await _openMarkdownEditor(tester, onResult: (_) => didReturn = true);

    final editorContext = tester.element(find.byType(MarkdownEditorScreen));
    expect(
      MediaQuery.viewInsetsOf(editorContext).bottom,
      240 / tester.view.devicePixelRatio,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.close));
    final _ = await tester.pumpAndSettle();
    expect(didReturn, isTrue);
  });

  testWidgets('unchanged Markdown editor closes without confirmation', (
    tester,
  ) async {
    var didReturn = false;
    await _openMarkdownEditor(tester, onResult: (_) => didReturn = true);

    final _ = await tester.binding.handlePopRoute();
    final _ = await tester.pumpAndSettle();

    expect(find.byType(AuraConfirmDialog), findsNothing);
    expect(find.byType(MarkdownEditorScreen), findsNothing);
    expect(didReturn, isTrue);
  });

  testWidgets(
    'explicit Cancel protects edits and returns null only after discard',
    (tester) async {
      String? result;
      var didReturn = false;
      await _openMarkdownEditor(
        tester,
        onResult: (value) {
          result = value;
          didReturn = true;
        },
      );
      await tester.enterText(_markdownEditorInput, _editedMarkdown);
      final input = tester.widget<EditableText>(_markdownEditorInput);
      final valueBeforeCancel = input.controller.value;
      await tester.tap(find.byIcon(Icons.close));
      final _ = await tester.pumpAndSettle();

      expect(find.byType(AuraConfirmDialog), findsOneWidget);
      expect(didReturn, isFalse);
      await tester.tap(find.text('Keep editing'));
      final _ = await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(_markdownEditorInput).controller.text,
        _editedMarkdown,
      );
      expect(input.controller.value, valueBeforeCancel);
      expect(input.focusNode.hasFocus, isTrue);
      await tester.tap(find.byIcon(Icons.close));
      final _ = await tester.pumpAndSettle();
      await tester.tap(find.text('Discard changes'));
      final _ = await tester.pumpAndSettle();
      expect(find.byType(MarkdownEditorScreen), findsNothing);
      expect(didReturn, isTrue);
      expect(result, isNull);
    },
  );

  testWidgets('Save returns Markdown edits without confirmation', (
    tester,
  ) async {
    String? result;
    await _openMarkdownEditor(tester, onResult: (value) => result = value);
    await tester.enterText(_markdownEditorInput, _editedMarkdown);
    await tester.tap(find.text('Apply'));
    final _ = await tester.pumpAndSettle();

    expect(find.byType(AuraConfirmDialog), findsNothing);
    expect(find.byType(MarkdownEditorScreen), findsNothing);
    expect(result, _editedMarkdown);
  });

  testWidgets('preserves composing text and link cursor offsets on Apply', (
    tester,
  ) async {
    String? result;
    await _openMarkdownEditor(tester, onResult: (value) => result = value);
    await tester.showKeyboard(_markdownEditorInput);
    const value = TextEditingValue(
      text: 'file_name_x and [# a](https://example.com)',
      selection: TextSelection.collapsed(offset: 20),
      composing: TextRange(start: 17, end: 20),
    );
    tester.testTextInput.updateEditingValue(value);
    await tester.pump();
    final controller = tester
        .widget<EditableText>(_markdownEditorInput)
        .controller;
    expect(controller.value, value);
    await tester.tap(find.text('Apply'));
    final _ = await tester.pumpAndSettle();
    expect(result, value.text);
  });

  testWidgets('preview renders toolbar-formatted markdown and empty drafts', (
    tester,
  ) async {
    await _openMarkdownEditor(
      tester,
      onResult: (value) => fail('Unexpected editor close: $value'),
    );
    await tester.enterText(_markdownEditorInput, 'Latest unsaved draft');
    await tester.tap(find.byIcon(Icons.title));
    final _ = await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Preview'));
    final _ = await tester.pumpAndSettle();

    expect(find.byType(GptMarkdown), findsOneWidget);
    expect(
      tester.widget<GptMarkdown>(find.byType(GptMarkdown)).data,
      '# Latest unsaved draft',
    );
    expect(_markdownEditorInput.hitTestable(), findsNothing);

    await tester.tap(find.bySemanticsLabel('Edit Markdown'));
    final _ = await tester.pumpAndSettle();
    await tester.enterText(_markdownEditorInput, '');
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Preview'));
    final _ = await tester.pumpAndSettle();

    expect(find.text('Nothing to preview yet'), findsOneWidget);
  });

  testWidgets('only rendered preview opens Markdown links', (tester) async {
    final launchedUrls = <String>[];
    _mockUrlLauncher(tester, (call) async {
      launchedUrls.add((call.arguments as Map)['url'] as String);

      return true;
    });
    await _openMarkdownEditor(
      tester,
      onResult: (value) => fail('Unexpected editor close: $value'),
      initialMarkdown: '[Open docs](https://docs.example.com/reference)',
    );

    expect(find.byType(GptMarkdown), findsNothing);
    final input = tester.widget<EditableText>(_markdownEditorInput);
    final linkOffset = input.controller.text.indexOf('https://');
    expect(linkOffset, isNonNegative);
    final renderEditable = tester
        .state<EditableTextState>(_markdownEditorInput)
        .renderEditable;
    final linkTapPosition = renderEditable
        .getLocalRectForCaret(.new(offset: linkOffset + 12))
        .center;
    await tester.tapAt(renderEditable.localToGlobal(linkTapPosition));
    final _ = await tester.pumpAndSettle();
    expect(find.byType(AuraConfirmDialog), findsNothing);
    expect(launchedUrls, isEmpty);

    await tester.tap(find.bySemanticsLabel('Preview'));
    final _ = await tester.pumpAndSettle();
    expect(find.byType(GptMarkdown), findsOneWidget);
    await tapMarkdownLink(tester, 'Open docs');
    final _ = await tester.pumpAndSettle();
    expect(find.textContaining('Host: docs.example.com'), findsOneWidget);
    expect(launchedUrls, isEmpty);

    await tester.tap(find.text('Open link'));
    final _ = await tester.pumpAndSettle();
    expect(launchedUrls, ['https://docs.example.com/reference']);
  });

  testWidgets('source preview restores selection and accessible toggle state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await _openMarkdownEditor(
        tester,
        onResult: (value) => fail('Unexpected editor close: $value'),
      );
      await tester.showKeyboard(_markdownEditorInput);
      final editable = tester.widget<EditableText>(_markdownEditorInput);
      final controller = editable.controller
        ..value = const TextEditingValue(
          text: 'before selected after',
          selection: .new(baseOffset: 7, extentOffset: 15),
        );
      final focusNode = editable.focusNode;
      final sourceValue = controller.value;
      final _ = await tester.pumpAndSettle();

      final sourceToggle = tester
          .getSemantics(find.bySemanticsLabel('Preview'))
          .getSemanticsData();
      expect(sourceToggle.flagsCollection.isToggled, ui.Tristate.isFalse);
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.bySemanticsLabel('Preview'));
      final _ = await tester.pumpAndSettle();

      final previewToggle = tester
          .getSemantics(find.bySemanticsLabel('Edit Markdown'))
          .getSemanticsData();
      expect(previewToggle.flagsCollection.isToggled, ui.Tristate.isTrue);
      expect(find.byTooltip('Edit Markdown'), findsOneWidget);
      expect(controller.value, sourceValue);
      expect(focusNode.hasFocus, isFalse);
      await _sendControlShortcut(tester, .keyB);
      expect(controller.value, sourceValue);

      await tester.tap(find.bySemanticsLabel('Edit Markdown'));
      final _ = await tester.pumpAndSettle();

      expect(controller.value, sourceValue);
      expect(focusNode.hasFocus, isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('preview round trip preserves toolbar undo history', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await _openMarkdownEditor(
        tester,
        onResult: (value) => fail('Unexpected editor close: $value'),
      );
      await tester.showKeyboard(_markdownEditorInput);
      final editable = tester.widget<EditableText>(_markdownEditorInput);
      final controller = editable.controller
        ..value = const TextEditingValue(
          text: 'text',
          selection: .new(baseOffset: 0, extentOffset: 4),
        );
      final focusNode = editable.focusNode;
      final originalValue = controller.value;
      final _ = await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.format_bold));
      final _ = await tester.pumpAndSettle();
      final boldValue = controller.value;
      expect(boldValue.text, '**text**');

      await tester.tap(find.bySemanticsLabel('Preview'));
      final _ = await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isFalse);
      expect(find.byIcon(Icons.format_bold).hitTestable(), findsNothing);
      expect(find.bySemanticsLabel('Bold'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Edit Markdown'));
      final _ = await tester.pumpAndSettle();
      expect(controller.value, boldValue);
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.byIcon(Icons.undo));
      final _ = await tester.pumpAndSettle();

      expect(controller.value, originalValue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('keyboard shortcuts keep focus, preview, and undo state', (
    tester,
  ) async {
    await _openMarkdownEditor(
      tester,
      onResult: (value) => fail('Unexpected editor close: $value'),
    );
    await tester.showKeyboard(_markdownEditorInput);
    final editable = tester.widget<EditableText>(_markdownEditorInput);
    final controller = editable.controller
      ..value = const TextEditingValue(
        text: 'text',
        selection: .new(baseOffset: 0, extentOffset: 4),
      );
    final focusNode = editable.focusNode;
    final originalValue = controller.value;
    await tester.pump();

    await _sendControlShortcut(tester, .keyB);

    final formattedValue = controller.value;
    expect(controller.text, '**text**');
    expect(focusNode.hasFocus, isTrue);

    await tester.tap(find.bySemanticsLabel('Preview'));
    final _ = await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isFalse);

    await _sendControlShortcut(tester, .keyB);
    expect(controller.value, formattedValue);
    expect(find.bySemanticsLabel('Edit Markdown'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Edit Markdown'));
    final _ = await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);
    expect(controller.value, formattedValue);

    await tester.tap(find.byIcon(Icons.undo));
    final _ = await tester.pumpAndSettle();

    expect(controller.value, originalValue);
  });

  testWidgets('preview does not change the draft returned by Save', (
    tester,
  ) async {
    String? result;
    await _openMarkdownEditor(tester, onResult: (value) => result = value);
    await tester.enterText(_markdownEditorInput, '# Saved after preview');
    final _ = await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Preview'));
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Edit Markdown'));
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    final _ = await tester.pumpAndSettle();

    expect(find.byType(MarkdownEditorScreen), findsNothing);
    expect(result, '# Saved after preview');
  });

  testWidgets('numbered lists continue and native undo restores', (
    tester,
  ) async {
    await _openMarkdownEditor(
      tester,
      onResult: (value) => fail('Unexpected editor close: $value'),
    );
    final editor = find.byType(EditableText);
    await tester.showKeyboard(editor);
    final controller = tester.widget<EditableText>(editor).controller
      ..value = const .new(
        text: '1. first\n2. second',
        selection: .collapsed(offset: 8),
      );
    await tester.pump(const Duration(milliseconds: 600));

    tester.testTextInput.updateEditingValue(
      const .new(
        text: '1. first\n\n2. second',
        selection: .collapsed(offset: 9),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(controller.text, '1. first\n2. \n3. second');
    expect(controller.selection, const TextSelection.collapsed(offset: 12));

    final _ = await tester.sendKeyDownEvent(.controlLeft);
    final _ = await tester.sendKeyEvent(.keyZ);
    final _ = await tester.sendKeyUpEvent(.controlLeft);
    await tester.pump();
    expect(controller.text, '1. first\n2. second');
  });

  testWidgets('Tab indentation can be undone in the editor', (tester) async {
    await _openMarkdownEditor(
      tester,
      onResult: (value) => fail('Unexpected editor close: $value'),
    );
    final editor = find.byType(EditableText);
    await tester.showKeyboard(editor);
    const original = TextEditingValue(
      text: '- parent\n- sibling',
      selection: .collapsed(offset: 3),
    );
    final controller = tester.widget<EditableText>(editor).controller
      ..value = original;
    await tester.pump(const Duration(milliseconds: 600));

    final _ = await tester.sendKeyEvent(.tab);
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.text, '  - parent\n- sibling');
    expect(controller.selection, const TextSelection.collapsed(offset: 5));

    final _ = await tester.sendKeyDownEvent(.controlLeft);
    final _ = await tester.sendKeyEvent(.keyZ);
    final _ = await tester.sendKeyUpEvent(.controlLeft);
    await tester.pump();
    expect(controller.value, original);
  });

  testWidgets('Shift+Tab outdents a nested list item in the editor', (
    tester,
  ) async {
    await _openMarkdownEditor(
      tester,
      onResult: (value) => fail('Unexpected editor close: $value'),
    );
    final editor = find.byType(EditableText);
    await tester.showKeyboard(editor);
    final controller = tester.widget<EditableText>(editor).controller
      ..value = const .new(
        text: '- parent\n  - child',
        selection: .collapsed(offset: 14),
      );
    await tester.pump();

    final _ = await tester.sendKeyDownEvent(.shiftLeft);
    final _ = await tester.sendKeyEvent(.tab);
    final _ = await tester.sendKeyUpEvent(.shiftLeft);
    await tester.pump();

    expect(controller.text, '- parent\n- child');
    expect(controller.selection, const TextSelection.collapsed(offset: 12));
  });

  testWidgets('editor input exits empty bullet on Enter', (tester) async {
    await _openMarkdownEditor(
      tester,
      onResult: (value) => fail('Unexpected editor close: $value'),
    );
    final editor = find.byType(EditableText);
    await tester.showKeyboard(editor);
    final controller = tester.widget<EditableText>(editor).controller
      ..value = const .new(
        text: '- first\n- ',
        selection: .collapsed(offset: 10),
      );
    await tester.pump();

    tester.testTextInput.updateEditingValue(
      const .new(text: '- first\n- \n', selection: .collapsed(offset: 11)),
    );
    await tester.pump();

    expect(controller.text, '- first\n');
    expect(controller.selection, const TextSelection.collapsed(offset: 8));
  });
}

Future<void> _openMarkdownEditor(
  WidgetTester tester, {
  required void Function(String?) onResult,
  FocusNode? sourceFocusNode,
  String initialMarkdown = _initialMarkdown,
  int? maxCharacters,
}) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(
      TestableApp(
        child: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                if (sourceFocusNode != null)
                  TextField(focusNode: sourceFocusNode),
                TextButton(
                  onPressed: () {
                    final _ = _showMarkdownEditor(
                      context,
                      initialMarkdown: initialMarkdown,
                      onResult: onResult,
                      maxCharacters: maxCharacters,
                    );
                  },
                  child: const Text('Open editor'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  });
  final _ = await tester.pumpAndSettle();
  if (sourceFocusNode != null) {
    sourceFocusNode.requestFocus();
    await tester.pump();
    expect(sourceFocusNode.hasFocus, isTrue);
  }
  await tester.tap(find.text('Open editor'));
  final _ = await tester.pumpAndSettle(const Duration(milliseconds: 500));
  expect(find.byType(MarkdownEditorScreen), findsOneWidget);
  expect(_markdownEditorInput, findsOneWidget);
}

Finder get _markdownEditorInput => find.descendant(
  of: find.byType(MarkdownEditorScreen),
  matching: find.byType(EditableText),
);

void _mockUrlLauncher(
  WidgetTester tester,
  Future<Object?> Function(MethodCall call) handler,
) {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger = tester.binding.defaultBinaryMessenger
    ..setMockMethodCallHandler(channel, handler);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

Future<void> _showMarkdownEditor(
  BuildContext context, {
  required String initialMarkdown,
  required void Function(String?) onResult,
  int? maxCharacters,
}) async {
  final result = await MarkdownEditorLauncher.show(
    context,
    options: (
      initialMarkdown: initialMarkdown,
      maxCharacters: maxCharacters,
      titleKey: maxCharacters == null
          ? LocaleKeys.markdown_editor_title
          : LocaleKeys.markdown_editor_resource_description,
      draftHintKey: maxCharacters == null
          ? LocaleKeys.markdown_editor_draft_hint
          : LocaleKeys.markdown_editor_resource_hint,
    ),
  );
  onResult(result);
}

Future<void> _sendControlShortcut(
  WidgetTester tester,
  LogicalKeyboardKey key,
) async {
  final _ = await tester.sendKeyDownEvent(.controlLeft);
  final _ = await tester.sendKeyDownEvent(key);
  final _ = await tester.sendKeyUpEvent(key);
  final _ = await tester.sendKeyUpEvent(.controlLeft);
  await tester.pump();
}
