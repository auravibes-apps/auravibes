import 'package:auravibes_app/features/markdown/widgets/markdown_editor_shortcut_scope.dart';
import 'package:auravibes_app/features/markdown/widgets/markdown_editor_toolbar.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildSubject({
    required TextEditingController controller,
    required FocusNode focusNode,
    FocusNode? otherFocusNode,
    TargetPlatform? platform,
    bool readOnly = false,
    bool enabled = true,
    bool shortcutsEnabled = true,
  }) {
    final shortcutController = MarkdownEditorShortcutController();

    return EasyLocalization(
      child: Builder(
        builder: (context) {
          return MaterialApp(
            home: AuraThemeScope(
              theme: .light,
              child: Theme(
                data: .new(platform: platform),
                child: Scaffold(
                  body: MarkdownEditorShortcutScope(
                    controller: shortcutController,
                    focusNode: focusNode,
                    enabled: shortcutsEnabled && enabled && !readOnly,
                    child: Column(
                      children: [
                        TextField(
                          controller: controller,
                          focusNode: focusNode,
                          readOnly: readOnly,
                          enabled: enabled,
                        ),
                        if (otherFocusNode case final otherFocusNode?)
                          TextField(focusNode: otherFocusNode),
                        MarkdownEditorToolbar(
                          controller: controller,
                          focusNode: focusNode,
                          shortcutController: shortcutController,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            locale: context.locale,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
          );
        },
      ),
      supportedLocales: const [Locale('en')],
      path: 'assets/i18n',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      useOnlyLangCode: true,
      useFallbackTranslations: true,
    );
  }

  Finder toolbarButton(IconData icon) => find.byWidgetPredicate(
    (widget) => widget is AuraIconButton && widget.icon == icon,
  );

  Future<void> pumpAndInit(WidgetTester tester, Widget widget) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(widget);
    });
    await tester.pump();
  }

  Future<void> sendShortcut(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool meta = false,
    bool control = false,
    bool shift = false,
    bool alt = false,
  }) async {
    final modifiers = [
      if (meta) LogicalKeyboardKey.metaLeft,
      if (control) LogicalKeyboardKey.controlLeft,
      if (shift) LogicalKeyboardKey.shiftLeft,
      if (alt) LogicalKeyboardKey.altLeft,
    ];
    for (final modifier in modifiers) {
      final _ = await tester.sendKeyDownEvent(modifier);
    }
    final _ = await tester.sendKeyDownEvent(key);
    final _ = await tester.sendKeyUpEvent(key);
    for (final modifier in modifiers.reversed) {
      final _ = await tester.sendKeyUpEvent(modifier);
    }
    await tester.pump();
  }

  group('MarkdownEditorToolbar', () {
    testWidgets('checks formatting at cursor boundaries around inline code', (
      tester,
    ) async {
      const text = '**first** `**code**` **last**';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      final bold = toolbarButton(Icons.format_bold);
      for (final offset in [text.indexOf('last'), text.indexOf('last') + 4]) {
        controller.selection = .collapsed(offset: offset);
        await tester.pump();
        expect(
          tester.widget<AuraIconButton>(bold).variant,
          AuraIconButtonVariant.filled,
        );
      }
      controller.selection = .collapsed(offset: text.indexOf('code'));
      await tester.pump();
      expect(
        tester.widget<AuraIconButton>(bold).variant,
        AuraIconButtonVariant.outlined,
      );
    });

    testWidgets('wraps overflowing actions in only one horizontal scroll', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });

    testWidgets('keeps editor focus when formatting selected text', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'bold');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      focusNode.requestFocus();
      await tester.pump();

      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(focusNode.hasFocus, isTrue);
      expect(controller.text, '**bold**');
    });

    testWidgets('does not replace the editor focus node key handler', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      KeyEventResult handleKeyEvent(FocusNode _, KeyEvent _) => .ignored;
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      focusNode.onKeyEvent = handleKeyEvent;

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      expect(identical(focusNode.onKeyEvent, handleKeyEvent), isTrue);
    });

    testWidgets('does not apply formatting shortcuts to a read-only field', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'text');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );

      await pumpAndInit(
        tester,
        buildSubject(
          controller: controller,
          focusNode: focusNode,
          platform: .windows,
          readOnly: true,
        ),
      );
      focusNode.requestFocus();
      await tester.pump();

      await sendShortcut(tester, .keyB, control: true);

      expect(focusNode.hasPrimaryFocus, isTrue);
      expect(controller.text, 'text');
    });

    testWidgets('does not apply formatting shortcuts when editor is disabled', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'text');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );

      await pumpAndInit(
        tester,
        buildSubject(
          controller: controller,
          focusNode: focusNode,
          platform: .windows,
          enabled: false,
          shortcutsEnabled: false,
        ),
      );
      focusNode.requestFocus();
      await tester.pump();

      await sendShortcut(tester, .keyB, control: true);

      expect(focusNode.hasPrimaryFocus, isFalse);
      expect(controller.text, 'text');
    });

    testWidgets('uses macOS Command shortcuts and records selection for undo', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'bold');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );
      final originalValue = controller.value;

      await pumpAndInit(
        tester,
        buildSubject(
          controller: controller,
          focusNode: focusNode,
          platform: .macOS,
        ),
      );
      focusNode.requestFocus();
      await tester.pump();

      await sendShortcut(tester, .keyB, control: true);
      expect(controller.text, 'bold');

      controller.value = originalValue;
      await tester.pump();
      await sendShortcut(tester, .keyB, meta: true);

      expect(controller.text, '**bold**');
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();

      expect(controller.value, originalValue);

      controller.value = const TextEditingValue(
        text: 'italic',
        selection: .new(baseOffset: 0, extentOffset: 6),
      );
      await tester.pump();
      await sendShortcut(tester, .keyI, meta: true);

      expect(controller.text, '*italic*');
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(
        controller.value,
        const TextEditingValue(
          text: 'italic',
          selection: .new(baseOffset: 0, extentOffset: 6),
        ),
      );
    });

    testWidgets('uses Control shortcuts on Windows and Linux', (tester) async {
      final controller = TextEditingController(text: 'text');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );

      for (final platform in [TargetPlatform.windows, TargetPlatform.linux]) {
        controller.value = const TextEditingValue(
          text: 'text',
          selection: .new(baseOffset: 0, extentOffset: 4),
        );
        await pumpAndInit(
          tester,
          buildSubject(
            controller: controller,
            focusNode: focusNode,
            platform: platform,
          ),
        );
        focusNode.requestFocus();
        await tester.pump();

        await sendShortcut(tester, .keyB, meta: true);
        expect(controller.text, 'text');
        await sendShortcut(tester, .keyB, control: true, shift: true);
        expect(controller.text, 'text');
        await sendShortcut(tester, .keyB, control: true, alt: true);
        expect(controller.text, 'text');
        await sendShortcut(tester, .keyB, control: true);
        expect(controller.text, '**text**');

        controller.value = const TextEditingValue(
          text: 'code',
          selection: .new(baseOffset: 0, extentOffset: 4),
        );
        await tester.pump();
        await sendShortcut(tester, .keyE, control: true);

        expect(controller.text, '`code`');
        expect(focusNode.hasFocus, isTrue);
      }
    });

    testWidgets('opens link insertion from the platform shortcut', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Documentation');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 13,
      );
      final originalValue = controller.value;

      await pumpAndInit(
        tester,
        buildSubject(
          controller: controller,
          focusNode: focusNode,
          platform: .macOS,
        ),
      );
      focusNode.requestFocus();
      await tester.pump();
      await sendShortcut(tester, .keyK, meta: true);
      final _ = await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      final fields = find.byType(TextField);
      expect(
        tester.widget<TextField>(fields.at(1)).controller?.text,
        'Documentation',
      );
      await tester.tap(fields.at(1));
      await tester.pump();
      await sendShortcut(tester, .keyB, meta: true);
      expect(controller.text, 'Documentation');
      await tester.enterText(fields.last, 'https://docs.example.com');
      await tester.tap(find.text('Confirm'));
      final _ = await tester.pumpAndSettle();

      expect(controller.text, '[Documentation](https://docs.example.com)');
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(controller.value, originalValue);
    });

    testWidgets(
      'does not handle editor shortcuts when another field has focus',
      (tester) async {
        final controller = TextEditingController(text: 'text');
        final focusNode = FocusNode();
        final otherFocusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);
        addTearDown(otherFocusNode.dispose);
        controller.selection = const TextSelection(
          baseOffset: 0,
          extentOffset: 4,
        );

        await pumpAndInit(
          tester,
          buildSubject(
            controller: controller,
            focusNode: focusNode,
            otherFocusNode: otherFocusNode,
            platform: .windows,
          ),
        );
        otherFocusNode.requestFocus();
        await tester.pump();
        await sendShortcut(tester, .keyB, control: true);

        expect(controller.text, 'text');
        expect(focusNode.hasFocus, isFalse);
        expect(otherFocusNode.hasFocus, isTrue);
      },
    );

    testWidgets('escaped inline delimiters are not toggled as formatting', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      for (final action in [
        (icon: Icons.format_italic, marker: '*', wrapper: '*'),
        (icon: Icons.format_italic, marker: '_', wrapper: '*'),
        (icon: Icons.code, marker: '`', wrapper: '`'),
      ]) {
        final text = '\\${action.marker}word${action.marker}';
        final contentStart = text.indexOf('word');
        controller.value = .new(
          text: text,
          selection: .new(
            baseOffset: contentStart,
            extentOffset: contentStart + 'word'.length,
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();

        expect(
          controller.text,
          '\\${action.marker}${action.wrapper}word'
          '${action.wrapper}${action.marker}',
        );
      }

      const evenBackslashText = r'\\*word*';
      controller.value = const TextEditingValue(
        text: evenBackslashText,
        selection: .new(baseOffset: 3, extentOffset: 7),
      );
      await tester.pump();
      await tester.tap(find.byIcon(Icons.format_italic));
      await tester.pump();

      expect(controller.text, r'\\word');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 2, extentOffset: 6),
      );
    });

    testWidgets('bold wrapping does not cross-pair existing spans', (
      tester,
    ) async {
      const text = '**one** and **two**';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      final selectionStart = text.indexOf(' and ');
      controller.selection = .new(
        baseOffset: selectionStart,
        extentOffset: selectionStart + ' and '.length,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();

      expect(controller.text, '**one**** and ****two**');
    });

    testWidgets('italic ignores literal multiplication operators', (
      tester,
    ) async {
      const text = '2 * 3 = 6. *word*';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      final selectionStart = text.indexOf('word');
      controller.selection = .new(
        baseOffset: selectionStart,
        extentOffset: selectionStart + 'word'.length,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.format_italic));
      await tester.pump();

      expect(controller.text, '2 * 3 = 6. word');
    });

    testWidgets('inline actions unwrap selected matching spans', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      for (final action in [
        (icon: Icons.format_bold, marker: '**', content: 'bold'),
        (
          icon: Icons.format_bold,
          marker: '**',
          content: '${String.fromCharCode(0x1F44B)}bold',
        ),
        (icon: Icons.format_italic, marker: '_', content: 'italic'),
        (icon: Icons.format_italic, marker: '*', content: 'italic'),
        (icon: Icons.code, marker: '`', content: 'code'),
      ]) {
        final text =
            'before ${action.marker}${action.content}'
            '${action.marker} after';
        final contentStart = text.indexOf(action.content);
        final unmarkedStart = contentStart - action.marker.length;
        controller.value = .new(
          text: text,
          selection: .new(
            baseOffset: contentStart,
            extentOffset: contentStart + action.content.length,
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();

        expect(controller.text, 'before ${action.content} after');
        expect(
          controller.selection,
          TextSelection(
            baseOffset: unmarkedStart,
            extentOffset: unmarkedStart + action.content.length,
          ),
        );
      }
    });

    testWidgets('selection of full span unwraps markers and selects text', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      for (final action in [
        (icon: Icons.format_bold, marker: '**', content: 'bold'),
        (icon: Icons.format_italic, marker: '_', content: 'italic'),
        (icon: Icons.code, marker: '`', content: 'code'),
        (
          icon: Icons.code,
          marker: '`',
          content: '${String.fromCharCode(0x0301)}x',
        ),
      ]) {
        final text =
            'before ${action.marker}${action.content}'
            '${action.marker} after';
        final markedStart = text.indexOf(action.marker);
        final contentStart = markedStart + action.marker.length;
        final unmarkedStart = markedStart;
        controller.value = .new(
          text: text,
          selection: .new(
            baseOffset: markedStart,
            extentOffset:
                contentStart + action.content.length + action.marker.length,
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();

        expect(controller.text, 'before ${action.content} after');
        expect(
          controller.selection,
          TextSelection(
            baseOffset: unmarkedStart,
            extentOffset: unmarkedStart + action.content.length,
          ),
        );
      }
    });

    testWidgets('format actions still wrap unformatted selections', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      for (final action in [
        (icon: Icons.format_bold, marker: '**', content: 'bold'),
        (icon: Icons.format_italic, marker: '*', content: 'italic'),
        (icon: Icons.code, marker: '`', content: 'code'),
      ]) {
        final text = 'before ${action.content} after';
        final contentStart = text.indexOf(action.content);
        controller.value = .new(
          text: text,
          selection: .new(
            baseOffset: contentStart,
            extentOffset: contentStart + action.content.length,
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();

        final wrapped = '${action.marker}${action.content}${action.marker}';
        expect(controller.text, 'before $wrapped after');
        expect(
          controller.selection,
          TextSelection.collapsed(offset: contentStart + wrapped.length),
        );
      }
    });

    testWidgets(
      'partial selection leaves existing formatting markers unchanged',
      (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );

        for (final action in [
          (icon: Icons.format_bold, marker: '**', content: 'bold'),
          (icon: Icons.format_italic, marker: '_', content: 'italic'),
          (icon: Icons.code, marker: '`', content: 'code'),
        ]) {
          final text =
              'before ${action.marker}${action.content}'
              '${action.marker} after';
          final contentStart = text.indexOf(action.content);
          final initialValue = TextEditingValue(
            text: text,
            selection: .new(
              baseOffset: contentStart + 1,
              extentOffset: contentStart + action.content.length - 1,
            ),
          );
          controller.value = initialValue;
          await tester.pump();

          await tester.tap(find.byIcon(action.icon));
          await tester.pump();

          expect(controller.value, initialValue);
          final undoButton = find.byWidgetPredicate(
            (widget) => widget is AuraIconButton && widget.icon == Icons.undo,
          );
          expect(tester.widget<AuraIconButton>(undoButton).onPressed, isNull);
        }
      },
    );

    testWidgets(
      'undo and redo restore wrapped and unwrapped values and selections',
      (tester) async {
        final controller = TextEditingController(text: 'bold');
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);
        controller.selection = const TextSelection(
          baseOffset: 0,
          extentOffset: 4,
        );
        final original = controller.value;

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );
        await tester.tap(find.byIcon(Icons.format_bold));
        await tester.pump();
        final wrapped = controller.value;
        expect(wrapped.text, '**bold**');

        await tester.tap(find.byIcon(Icons.undo));
        await tester.pump();
        expect(controller.value, original);
        await tester.tap(find.byIcon(Icons.redo));
        await tester.pump();
        expect(controller.value, wrapped);

        controller.selection = const TextSelection(
          baseOffset: 2,
          extentOffset: 6,
        );
        await tester.pump();
        final selectedWrapped = controller.value;
        await tester.tap(find.byIcon(Icons.format_bold));
        await tester.pump();
        final unwrapped = controller.value;
        expect(unwrapped.text, 'bold');
        expect(
          unwrapped.selection,
          const TextSelection(baseOffset: 0, extentOffset: 4),
        );

        await tester.tap(find.byIcon(Icons.undo));
        await tester.pump();
        expect(controller.value, selectedWrapped);
        await tester.tap(find.byIcon(Icons.redo));
        await tester.pump();
        expect(controller.value, unwrapped);
      },
    );

    testWidgets('shows active, inactive, and mixed inline formatting', (
      tester,
    ) async {
      const text = 'plain **bold**';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      final boldButton = toolbarButton(Icons.format_bold);
      Semantics toggleSemantics() {
        final state = find.ancestor(
          of: boldButton,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                (widget.properties.toggled != null ||
                    widget.properties.mixed != null),
          ),
        );
        expect(state, findsOneWidget);

        return tester.widget<Semantics>(state);
      }

      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.outlined,
      );
      expect(toggleSemantics().properties.toggled, isFalse);

      final boldStart = text.indexOf('bold');
      controller.selection = .collapsed(offset: boldStart + 1);
      await tester.pump();

      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.filled,
      );
      expect(toggleSemantics().properties.toggled, isTrue);

      controller.selection = .new(
        baseOffset: boldStart,
        extentOffset: boldStart + 'bold'.length,
      );
      await tester.pump();

      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.filled,
      );
      expect(toggleSemantics().properties.toggled, isTrue);

      controller.selection = .new(
        baseOffset: boldStart - '**'.length,
        extentOffset: text.length,
      );
      await tester.pump();

      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.filled,
      );
      expect(toggleSemantics().properties.toggled, isTrue);

      controller.selection = .new(baseOffset: 0, extentOffset: boldStart + 2);
      await tester.pump();

      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.outlined,
      );
      expect(
        find.byKey(const ValueKey('markdown-toolbar-mixed-indicator-bold')),
        findsOneWidget,
      );
      expect(toggleSemantics().properties.mixed, isTrue);
      expect(toggleSemantics().properties.toggled, isNull);

      controller.selection = const .new(
        baseOffset: 0,
        extentOffset: text.length,
      );
      await tester.pump();

      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.outlined,
      );
      expect(toggleSemantics().properties.mixed, isTrue);
      expect(toggleSemantics().properties.toggled, isNull);

      controller.value = const .new(
        text: 'plain',
        selection: TextSelection.collapsed(offset: 2),
      );
      await tester.pump();

      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.outlined,
      );
      expect(toggleSemantics().properties.mixed, isNull);
      expect(toggleSemantics().properties.toggled, isFalse);
    });

    testWidgets('tracks italic and inline code formatting', (tester) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      for (final action in [
        (icon: Icons.format_italic, name: 'italic', marker: '*'),
        (icon: Icons.code, name: 'code', marker: '`'),
      ]) {
        const content = 'word';
        final text = 'plain ${action.marker}$content${action.marker}';
        final contentStart = text.indexOf(content);
        controller.value = .new(
          text: text,
          selection: .collapsed(offset: contentStart + 1),
        );
        await tester.pump();

        final button = toolbarButton(action.icon);
        expect(
          tester.widget<AuraIconButton>(button).variant,
          AuraIconButtonVariant.filled,
        );

        controller.selection = .new(
          baseOffset: 0,
          extentOffset: contentStart + 2,
        );
        await tester.pump();

        expect(
          tester.widget<AuraIconButton>(button).variant,
          AuraIconButtonVariant.outlined,
        );
        expect(
          find.byKey(
            ValueKey('markdown-toolbar-mixed-indicator-${action.name}'),
          ),
          findsOneWidget,
        );
        final state = find.ancestor(
          of: button,
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.mixed == true,
          ),
        );
        expect(state, findsOneWidget);

        controller.selection = const TextSelection.collapsed(offset: 0);
        await tester.pump();
        expect(
          tester.widget<AuraIconButton>(button).variant,
          AuraIconButtonVariant.outlined,
        );
      }
    });

    testWidgets('ignores emphasis markers inside inline code', (tester) async {
      const text = '`**bold** and _italic_`';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      for (final action in [
        (icon: Icons.format_bold, text: 'bold'),
        (icon: Icons.format_italic, text: 'italic'),
      ]) {
        final contentStart = text.indexOf(action.text);
        controller.selection = .collapsed(offset: contentStart + 1);
        await tester.pump();

        expect(
          tester.widget<AuraIconButton>(toolbarButton(action.icon)).variant,
          AuraIconButtonVariant.outlined,
        );
        expect(
          tester.widget<AuraIconButton>(toolbarButton(Icons.code)).variant,
          AuraIconButtonVariant.filled,
        );
      }

      final boldMarkersStart = text.indexOf('**bold**');
      controller.selection = .new(
        baseOffset: boldMarkersStart,
        extentOffset: boldMarkersStart + '**bold**'.length,
      );
      await tester.pump();

      expect(
        tester.widget<AuraIconButton>(toolbarButton(Icons.format_bold)).variant,
        AuraIconButtonVariant.outlined,
      );
    });

    testWidgets('ignores emphasis markers inside fenced code blocks', (
      tester,
    ) async {
      const text =
          'before\n```\n**bold** and _italic_ and `literal`\n```\nafter';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      for (final action in [
        (icon: Icons.format_bold, text: 'bold'),
        (icon: Icons.format_italic, text: 'italic'),
        (icon: Icons.code, text: 'literal'),
      ]) {
        final contentStart = text.indexOf(action.text);
        controller.selection = .collapsed(offset: contentStart + 1);
        await tester.pump();

        expect(
          tester.widget<AuraIconButton>(toolbarButton(action.icon)).variant,
          AuraIconButtonVariant.outlined,
        );
      }
    });

    testWidgets('matches fenced code container prefixes when closing', (
      tester,
    ) async {
      for (final text in [
        '> ```\n> **literal**\n> ```',
        '- ```\n  **literal**\n  ```',
        '```\n- ```\n**literal**\n```',
      ]) {
        final controller = TextEditingController(text: text);
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );

        final literalStart = text.indexOf('literal');
        controller.selection = .collapsed(offset: literalStart + 1);
        await tester.pump();

        expect(
          tester
              .widget<AuraIconButton>(toolbarButton(Icons.format_bold))
              .variant,
          AuraIconButtonVariant.outlined,
        );
      }
    });

    testWidgets('updates inline state when undoing and redoing formatting', (
      tester,
    ) async {
      const text = '**bold**';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 2,
        extentOffset: 6,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      final boldButton = toolbarButton(Icons.format_bold);
      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.filled,
      );

      await tester.tap(boldButton);
      await tester.pump();
      expect(controller.text, 'bold');
      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.outlined,
      );

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(controller.text, text);
      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.filled,
      );

      await tester.tap(find.byIcon(Icons.redo));
      await tester.pump();
      expect(controller.text, 'bold');
      expect(
        tester.widget<AuraIconButton>(boldButton).variant,
        AuraIconButtonVariant.outlined,
      );
    });

    testWidgets('preserves selection through block formatting and undo', (
      tester,
    ) async {
      const text = 'first\nsecond';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const .new(
        baseOffset: 0,
        extentOffset: text.length,
      );
      final initialSelection = controller.selection;

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );

      await tester.tap(find.byIcon(Icons.title));
      await tester.pump();

      expect(controller.text, '# first\n# second');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 2, extentOffset: text.length + 4),
      );

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(controller.text, text);
      expect(controller.selection, initialSelection);

      await tester.tap(find.byIcon(Icons.redo));
      await tester.pump();
      expect(controller.text, '# first\n# second');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 2, extentOffset: text.length + 4),
      );
    });

    testWidgets('formats a selected single line as a heading or quote', (
      tester,
    ) async {
      for (final action in [
        (icon: Icons.title, prefix: '# '),
        (icon: Icons.format_quote, prefix: '> '),
      ]) {
        const content = 'selected line';
        final controller = TextEditingController(text: content);
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);
        controller.selection = const .new(
          baseOffset: 0,
          extentOffset: content.length,
        );

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();

        expect(controller.text, '${action.prefix}$content');
        expect(
          controller.selection,
          TextSelection(
            baseOffset: action.prefix.length,
            extentOffset: action.prefix.length + content.length,
          ),
        );
      }
    });

    testWidgets('formats only the current line at a collapsed caret', (
      tester,
    ) async {
      for (final action in [
        (icon: Icons.title, prefix: '# '),
        (icon: Icons.format_quote, prefix: '> '),
      ]) {
        const text = 'before\ncurrent line\nafter';
        final currentLineOffset = text.indexOf('current line');
        final caretOffset = currentLineOffset + 3;
        final controller = TextEditingController(text: text);
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);
        controller.selection = .collapsed(offset: caretOffset);

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();

        final formattedText = 'before\n${action.prefix}current line\nafter';
        expect(controller.text, formattedText);
        expect(
          controller.selection,
          TextSelection.collapsed(offset: caretOffset + action.prefix.length),
        );

        await tester.tap(find.byIcon(Icons.undo));
        await tester.pump();
        expect(controller.text, text);
        expect(
          controller.selection,
          TextSelection.collapsed(offset: caretOffset),
        );

        await tester.tap(find.byIcon(Icons.redo));
        await tester.pump();
        expect(controller.text, formattedText);
        expect(
          controller.selection,
          TextSelection.collapsed(offset: caretOffset + action.prefix.length),
        );
      }
    });

    testWidgets('removes heading and blockquote markers on repeated toggle', (
      tester,
    ) async {
      for (final action in [
        (icon: Icons.title, prefix: '# '),
        (icon: Icons.format_quote, prefix: '> '),
      ]) {
        const content = 'first\nsecond';
        final controller = TextEditingController(
          text: '${action.prefix}first\n${action.prefix}second',
        );
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);
        controller.selection = .new(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();
        expect(controller.text, content);
      }
    });

    for (final action in [
      (icon: Icons.title, prefix: '# '),
      (icon: Icons.format_list_bulleted, prefix: '- '),
      (icon: Icons.format_list_numbered, prefix: '1. '),
      (icon: Icons.format_quote, prefix: '> '),
    ]) {
      testWidgets('${action.prefix}prefixes empty content', (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );

        await tester.tap(find.byIcon(action.icon));
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(controller.text, action.prefix);
        expect(controller.selection.baseOffset, action.prefix.length);
      });
    }

    testWidgets('link dialog prefills selected text and inserts destination', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Documentation');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 13,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();

      final fields = find.byType(TextField);
      expect(
        tester.widget<TextField>(fields.at(1)).controller?.text,
        'Documentation',
      );
      expect(controller.text, 'Documentation');
      await tester.enterText(fields.last, 'https://docs.example.com');
      await tester.tap(find.text('Confirm'));
      final _ = await tester.pumpAndSettle();

      expect(controller.text, '[Documentation](https://docs.example.com)');
      expect(controller.selection.isCollapsed, isTrue);
      expect(controller.selection.baseOffset, controller.text.length);
      expect(focusNode.hasFocus, isTrue);
      expect(find.bySemanticsLabel('Link'), findsOneWidget);
    });

    testWidgets('link dialog edits the link at the caret in place', (
      tester,
    ) async {
      const text = 'Read [documentation](https://old.example/guide) carefully';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = .collapsed(
        offset: text.indexOf('documentation') + 5,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();

      final fields = find.byType(TextField);
      expect(
        tester.widget<TextField>(fields.at(1)).controller?.text,
        'documentation',
      );
      expect(
        tester.widget<TextField>(fields.last).controller?.text,
        'https://old.example/guide',
      );
      await tester.enterText(fields.at(1), 'API docs');
      await tester.enterText(fields.last, 'https://new.example/api');
      await tester.tap(find.text('Confirm'));
      final _ = await tester.pumpAndSettle();

      expect(
        controller.text,
        'Read [API docs](https://new.example/api) carefully',
      );
      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('link dialog detects a caret adjacent to the link', (
      tester,
    ) async {
      const text = 'Read [guide](https://guide.example) now';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = .collapsed(offset: text.indexOf(') now') + 1);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();

      final fields = find.byType(TextField);
      expect(tester.widget<TextField>(fields.at(1)).controller?.text, 'guide');
      expect(
        tester.widget<TextField>(fields.last).controller?.text,
        'https://guide.example',
      );
      await tester.tap(find.text('Cancel'));
      final _ = await tester.pumpAndSettle();
    });

    testWidgets(
      'selected markdown link updates without changing surrounding text',
      (tester) async {
        const text = 'before [guide](https://old.example) after';
        final controller = TextEditingController(text: text);
        final focusNode = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusNode.dispose);
        final linkStart = text.indexOf('[guide]');
        final linkEnd = text.indexOf(') after') + 1;
        controller.selection = .new(
          baseOffset: linkEnd,
          extentOffset: linkStart,
          isDirectional: true,
        );
        final initialValue = controller.value;

        await pumpAndInit(
          tester,
          buildSubject(controller: controller, focusNode: focusNode),
        );
        await tester.tap(find.byIcon(Icons.link));
        await tester.pump();

        final fields = find.byType(TextField);
        expect(
          tester.widget<TextField>(fields.at(1)).controller?.text,
          'guide',
        );
        expect(
          tester.widget<TextField>(fields.last).controller?.text,
          'https://old.example',
        );
        await tester.enterText(fields.at(1), 'handbook');
        await tester.enterText(fields.last, 'https://new.example');
        await tester.tap(find.text('Confirm'));
        final _ = await tester.pumpAndSettle();

        expect(controller.text, 'before [handbook](https://new.example) after');
        final updatedValue = controller.value;
        await tester.tap(find.byIcon(Icons.undo));
        await tester.pump();
        expect(controller.value, initialValue);
        await tester.tap(find.byIcon(Icons.redo));
        await tester.pump();
        expect(controller.value, updatedValue);
      },
    );

    testWidgets('canceling link edit preserves text and selection', (
      tester,
    ) async {
      const text = 'before [guide](https://guide.example) after';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      final linkStart = text.indexOf('[guide]');
      final linkEnd = text.indexOf(') after') + 1;
      controller.selection = .new(
        baseOffset: linkEnd,
        extentOffset: linkStart,
        isDirectional: true,
      );
      final initialValue = controller.value;

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      final _ = await tester.pumpAndSettle();

      expect(controller.value, initialValue);
    });

    testWidgets('edits a link destination containing parentheses', (
      tester,
    ) async {
      const text =
          'Read [source](https://example.com/path_(with_parentheses)) next';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = .collapsed(
        offset: text.indexOf('with_parentheses') + 3,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();

      final fields = find.byType(TextField);
      expect(tester.widget<TextField>(fields.at(1)).controller?.text, 'source');
      expect(
        tester.widget<TextField>(fields.last).controller?.text,
        'https://example.com/path_(with_parentheses)',
      );
      await tester.enterText(fields.at(1), 'guide');
      await tester.enterText(fields.last, 'https://new.example/path_(updated)');
      await tester.tap(find.text('Confirm'));
      final _ = await tester.pumpAndSettle();

      expect(
        controller.text,
        'Read [guide](https://new.example/path_(updated)) next',
      );
    });

    testWidgets('selection spanning multiple links keeps insertion behavior', (
      tester,
    ) async {
      const text =
          'See [one](https://one.example) and [two](https://two.example) now';
      final controller = TextEditingController(text: text);
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      final selectionStart = text.indexOf('[one]');
      final selectionEnd =
          text.indexOf('[two]') + '[two](https://two.example)'.length;
      controller.selection = .new(
        baseOffset: selectionStart,
        extentOffset: selectionEnd,
      );
      final selectedText = controller.selection.textInside(text);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();

      final fields = find.byType(TextField);
      expect(
        tester.widget<TextField>(fields.at(1)).controller?.text,
        selectedText,
      );
      await tester.enterText(fields.last, 'https://combined.example');
      await tester.tap(find.text('Confirm'));
      final _ = await tester.pumpAndSettle();

      expect(
        controller.text,
        'See [$selectedText](https://combined.example) now',
      );
    });

    testWidgets('link dialog uses localized placeholder for empty selection', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();

      final fields = find.byType(TextField);
      expect(tester.widget<TextField>(fields.at(1)).controller?.text, isEmpty);
      expect(
        tester.widget<TextField>(fields.at(1)).decoration?.hintText,
        'Link text',
      );
      await tester.enterText(fields.last, 'https://example.com');
      await tester.tap(find.text('Confirm'));
      final _ = await tester.pumpAndSettle();

      expect(controller.text, '[Link text](https://example.com)');
      expect(controller.selection.textInside(controller.text), 'Link text');
    });

    testWidgets('link dialog rejects blank destination and cancel is inert', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'read more');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );
      final initialValue = controller.value;

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.link));
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      expect(find.text('Enter a destination URL'), findsOneWidget);
      expect(controller.value, initialValue);
      await tester.tap(find.text('Cancel'));
      final _ = await tester.pumpAndSettle();

      expect(controller.value, initialValue);
      expect(find.bySemanticsLabel('Link'), findsOneWidget);
    });

    testWidgets('task action preserves indentation and multiline selection', (
      tester,
    ) async {
      final controller = TextEditingController(
        text: '  first\n\tsecond\nthird',
      );
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 2,
        extentOffset: 15,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.checklist));
      await tester.pump();

      expect(controller.text, '  - [ ] first\n\t- [ ] second\nthird');
      expect(
        controller.selection.textInside(controller.text),
        'first\n\t- [ ] second',
      );
      expect(find.bySemanticsLabel('Task list'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(controller.text, '  first\n\tsecond\nthird');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 2, extentOffset: 15),
      );
    });

    testWidgets('task action inserts at caret and skips existing markers', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.checklist));
      await tester.pump();
      expect(controller.text, '- [ ] ');
      expect(controller.selection, const TextSelection.collapsed(offset: 6));

      controller
        ..text = 'a line'
        ..selection = const TextSelection.collapsed(offset: 2);
      await tester.tap(find.byIcon(Icons.checklist));
      await tester.pump();
      expect(controller.text, '- [ ] a line');
      expect(controller.selection, const TextSelection.collapsed(offset: 8));

      controller
        ..text = '- [x] done\n- [ ] next'
        ..selection = const TextSelection(baseOffset: 0, extentOffset: 20);
      await tester.tap(find.byIcon(Icons.checklist));
      await tester.pump();
      expect(controller.text, '- [x] done\n- [ ] next');
    });

    testWidgets('task action converts bullets and keeps backward selection', (
      tester,
    ) async {
      final cafe = 'caf${String.fromCharCode(0xe9)}';
      final controller = TextEditingController(
        text: '- item\n- [x] done\n  $cafe\n- last',
      );
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = .new(
        baseOffset: controller.text.length,
        extentOffset: 0,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.checklist));
      await tester.pump();

      expect(
        controller.text,
        '- [ ] item\n- [x] done\n  - [ ] $cafe\n- [ ] last',
      );
      expect(controller.selection.baseOffset, controller.text.length);
      expect(controller.selection.extentOffset, 6);
    });

    testWidgets('numbers every selected line in order', (tester) async {
      final controller = TextEditingController(text: 'one\ntwo\nthree');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 1,
        extentOffset: 6,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.format_list_numbered));
      await tester.pump();

      expect(controller.text, '1. one\n2. two\nthree');
      expect(controller.selection, const TextSelection.collapsed(offset: 13));
    });

    testWidgets('undo restores the last toolbar text and selection', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'bold');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 4,
        extentOffset: 0,
      );
      final initialValue = controller.value;

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      final undoButton = find.byWidgetPredicate(
        (widget) => widget is AuraIconButton && widget.icon == Icons.undo,
      );
      expect(tester.widget<AuraIconButton>(undoButton).onPressed, isNull);

      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();
      expect(tester.widget<AuraIconButton>(undoButton).onPressed, isNotNull);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();

      expect(controller.value, initialValue);
      expect(tester.widget<AuraIconButton>(undoButton).onPressed, isNull);
      expect(find.bySemanticsLabel('Undo'), findsOneWidget);
    });

    testWidgets('undo and redo restore multiple actions and selections', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'text');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );
      final original = controller.value;

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();
      controller.selection = .new(
        baseOffset: 0,
        extentOffset: controller.text.length,
      );
      await tester.tap(find.byIcon(Icons.format_italic));
      await tester.pump();
      expect(controller.text, '***text***');

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();

      expect(controller.text, '**text**');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 8),
      );

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      expect(controller.value, original);

      final redoButton = find.byWidgetPredicate(
        (widget) => widget is AuraIconButton && widget.icon == Icons.redo,
      );
      expect(tester.widget<AuraIconButton>(redoButton).onPressed, isNotNull);
      await tester.tap(find.byIcon(Icons.redo));
      await tester.pump();
      expect(controller.text, '**text**');
      await tester.tap(find.byIcon(Icons.redo));
      await tester.pump();
      expect(controller.text, '***text***');
      expect(find.bySemanticsLabel('Redo'), findsOneWidget);
      expect(tester.widget<AuraIconButton>(redoButton).onPressed, isNull);
    });

    testWidgets('new toolbar action after undo clears redo', (tester) async {
      final controller = TextEditingController(text: 'text');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.format_italic));
      await tester.pump();

      expect(controller.text, '*text*');
      final redoButton = find.byWidgetPredicate(
        (widget) => widget is AuraIconButton && widget.icon == Icons.redo,
      );
      expect(tester.widget<AuraIconButton>(redoButton).onPressed, isNull);
    });

    testWidgets('typing after undo discards stale redo', (tester) async {
      final controller = TextEditingController(text: 'text');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'typed');
      await tester.pump();

      expect(controller.text, 'typed');
      final redoButton = find.byWidgetPredicate(
        (widget) => widget is AuraIconButton && widget.icon == Icons.redo,
      );
      expect(tester.widget<AuraIconButton>(redoButton).onPressed, isNull);
    });

    testWidgets('typing invalidates toolbar undo without changing typed text', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'bold');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 4,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '**bold** typed');
      await tester.pump();

      final undoButton = find.byWidgetPredicate(
        (widget) => widget is AuraIconButton && widget.icon == Icons.undo,
      );
      expect(tester.widget<AuraIconButton>(undoButton).onPressed, isNull);
      expect(controller.text, '**bold** typed');
    });

    testWidgets('keeps multiline code formatting fenced', (tester) async {
      final controller = TextEditingController(text: 'first\nsecond');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 12,
      );

      await pumpAndInit(
        tester,
        buildSubject(controller: controller, focusNode: focusNode),
      );
      await tester.tap(find.byIcon(Icons.code));
      await tester.pump();

      expect(controller.text, '```\nfirst\nsecond\n```');
      expect(controller.selection, const TextSelection.collapsed(offset: 20));
    });
  });
}
