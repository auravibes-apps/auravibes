import 'package:auravibes_app/services/marionette/marionette_aura_ui_support.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:flutter/widgets.dart'
    show
        BuildContext,
        Column,
        Container,
        Element,
        FormField,
        SingleChildScrollView,
        SizedBox,
        State,
        StatelessWidget,
        Text,
        ValueKey,
        Widget;
import 'package:flutter_test/flutter_test.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:material_ui/material_ui.dart'
    as material_ui
    show Icons, MaterialApp, Scaffold, TextField, TextFormField;

void main() {
  testWidgets('recognizes and stops at Aura controls', (tester) async {
    final configuration = _configuration();
    final controls = <Widget>[
      AuraPressable(
        child: const Text('Press'),
        color: AuraTheme.light.colors.primary,
      ),
      const AuraIconButton(icon: material_ui.Icons.add),
      const AuraCheckbox(value: false, onChanged: null),
      const AuraCheckboxListTile(
        value: false,
        onChanged: null,
        title: Text('Check'),
      ),
      const AuraSwitch(value: false, onChanged: null),
      const AuraRadioListTile<String>(
        value: 'one',
        groupValue: null,
        onChanged: null,
        title: Text('Radio'),
      ),
      const AuraSlider(value: 0.5, onChanged: null),
      const AuraFloatingActionButton(
        onPressed: _noop,
        icon: material_ui.Icons.add,
        heroTag: ValueKey('recognition'),
      ),
    ];
    final plain = Container(key: const ValueKey('plain'));

    await tester.pumpWidget(
      _TestApp(child: Column(children: [...controls, plain])),
    );

    for (final control in controls) {
      final element = _element(tester, control);
      expect(configuration.isElementInteractive(element), isTrue);
      expect(configuration.shouldStopAtElement(element), isTrue);
    }

    final plainElement = _element(tester, plain);
    expect(configuration.isElementInteractive(plainElement), isFalse);
    expect(configuration.shouldStopAtElement(plainElement), isFalse);
  });

  testWidgets('extracts Aura labels, fallbacks, and slider values', (
    tester,
  ) async {
    final configuration = _configuration();
    final cases = <MapEntry<Widget, String>>[
      .new(
        AuraPressable(
          child: const SizedBox.shrink(),
          color: AuraTheme.light.colors.primary,
          semanticLabel: 'Press action',
        ),
        'Press action',
      ),
      const .new(
        AuraCheckbox(value: false, onChanged: null, semanticLabel: 'Check'),
        'Check',
      ),
      const .new(
        AuraCheckboxListTile(
          value: false,
          onChanged: null,
          title: Text('Check'),
          semanticLabel: 'Check row',
        ),
        'Check row',
      ),
      const .new(
        AuraSwitch(value: false, onChanged: null, semanticLabel: 'Switch'),
        'Switch',
      ),
      const .new(
        AuraRadioListTile<String>(
          value: 'one',
          groupValue: null,
          onChanged: null,
          title: Text('Radio'),
          semanticLabel: 'Radio choice',
        ),
        'Radio choice',
      ),
      const .new(
        AuraIconButton(
          icon: material_ui.Icons.add,
          semanticLabel: 'Add',
          tooltip: 'Add item',
        ),
        'Add',
      ),
      const .new(
        AuraFloatingActionButton(
          onPressed: _noop,
          icon: material_ui.Icons.save,
          heroTag: ValueKey('save'),
          semanticLabel: 'Save',
        ),
        'Save',
      ),
      const .new(
        AuraIconButton(icon: material_ui.Icons.close, tooltip: 'Close'),
        'Close',
      ),
      const .new(
        AuraFloatingActionButton.extended(
          onPressed: _noop,
          icon: material_ui.Icons.add,
          text: 'Create',
          heroTag: ValueKey('create'),
        ),
        'Create',
      ),
      .new(
        AuraSlider(
          value: 0.5,
          onChanged: null,
          semanticLabel: 'Volume',
          valueFormatter: (value) => '${(value * 100).round()}%',
        ),
        'Volume: 50%',
      ),
      const .new(AuraSlider(value: 0.25, onChanged: null), '0.25'),
      .new(
        AuraSlider(
          value: 0.25,
          onChanged: null,
          semanticLabel: '  ',
          valueFormatter: (_) => '  ',
        ),
        '0.25',
      ),
    ];
    const blankLabel = AuraIconButton(
      icon: material_ui.Icons.more_horiz,
      semanticLabel: '  ',
      tooltip: '  ',
    );
    final plain = Container(key: const ValueKey('plain-text'));

    await tester.pumpWidget(
      _TestApp(
        child: Column(
          children: [...cases.map((entry) => entry.key), blankLabel, plain],
        ),
      ),
    );

    for (final entry in cases) {
      expect(
        configuration.extractTextFromWidget(_element(tester, entry.key)),
        entry.value,
      );
    }
    expect(
      configuration.extractTextFromWidget(_element(tester, blankLabel)),
      isNull,
    );
    expect(
      configuration.extractTextFromWidget(_element(tester, plain)),
      isNull,
    );
  });

  testWidgets('maps Aura toggles and radio controls', (tester) async {
    final configuration = _configuration();
    const check = AuraCheckbox(value: false, onChanged: null);
    const checkTile = AuraCheckboxListTile(
      value: false,
      onChanged: null,
      title: Text('Check'),
    );
    const toggle = AuraSwitch(value: false, onChanged: null);
    const radio = AuraRadioListTile<String>(
      value: 'one',
      groupValue: null,
      onChanged: null,
      title: Text('Radio'),
    );
    final plain = Container(key: const ValueKey('kind'));

    await tester.pumpWidget(
      _TestApp(
        child: Column(children: [check, checkTile, toggle, radio, plain]),
      ),
    );

    expect(
      configuration.controlKindFor(_element(tester, check)),
      MarionetteControlKind.toggle,
    );
    expect(
      configuration.controlKindFor(_element(tester, checkTile)),
      MarionetteControlKind.toggle,
    );
    expect(
      configuration.controlKindFor(_element(tester, toggle)),
      MarionetteControlKind.toggle,
    );
    expect(
      configuration.controlKindFor(_element(tester, radio)),
      MarionetteControlKind.radio,
    );
    expect(configuration.controlKindFor(_element(tester, plain)), isNull);
  });

  testWidgets('uses AuraInput semantic label for descendant fields', (
    tester,
  ) async {
    final configuration = _configuration();
    final labeledField = FormField<String>(
      builder: (_) => const SizedBox.shrink(),
    );
    final blankField = FormField<String>(
      builder: (_) => const SizedBox.shrink(),
    );
    final labeledInput = _AuraInputFieldFixture(
      child: labeledField,
      semanticLabel: 'Search messages',
    );
    final blankInput = _AuraInputFieldFixture(
      child: blankField,
      semanticLabel: '  ',
    );

    await tester.pumpWidget(
      _TestApp(child: Column(children: [labeledInput, blankInput])),
    );

    expect(
      configuration.fieldLabelFor(_element(tester, labeledField)),
      'Search messages',
    );
    expect(configuration.fieldLabelFor(_element(tester, blankField)), isNull);
    expect(configuration.fieldLabelFor(_element(tester, labeledInput)), isNull);
  });

  testWidgets('accepts Material UI field classes', (tester) async {
    final configuration = _configuration();
    const field = material_ui.TextField();
    final formField = material_ui.TextFormField();

    await tester.pumpWidget(
      material_ui.MaterialApp(
        home: material_ui.Scaffold(body: Column(children: [field, formField])),
      ),
    );

    expect(configuration.fieldLabelFor(_element(tester, field)), isNull);
    expect(configuration.fieldLabelFor(_element(tester, formField)), isNull);
  });
}

MarionetteConfiguration _configuration() =>
    MarionetteAuraUiSupport.createConfiguration(logCollector: .new());

Element _element(WidgetTester tester, Widget widget) =>
    tester.element(find.byWidget(widget));

void _noop() {
  final _ = Object();
}

class _TestApp extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AuraThemeScope(
    theme: .light,
    child: material_ui.MaterialApp(
      home: material_ui.Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

class _AuraInputFieldFixture extends AuraInput {
  const new({required this.child, super.semanticLabel});

  final Widget child;

  @override
  State<_AuraInputFieldFixture> createState() => _AuraInputFieldFixtureState();
}

class _AuraInputFieldFixtureState extends State<_AuraInputFieldFixture> {
  @override
  Widget build(BuildContext context) => widget.child;
}
