import 'package:auravibes_ui/ui.dart';
import 'package:flutter/widgets.dart' show Element, FormField, Widget;
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_material/marionette_material.dart';
import 'package:material_ui/material_ui.dart' show TextField, TextFormField;

/// Marionette adapters for AuraVibes controls.
abstract final class MarionetteAuraUiSupport {
  /// Builds Marionette configuration with Aura and Material UI support.
  static MarionetteConfiguration createConfiguration({
    required PrintLogCollector logCollector,
  }) => MarionetteConfiguration(
    isInteractiveElement: _isAuraInteractiveElement,
    shouldStopTraversalAtElement: _shouldStopAtAuraControl,
    extractText: _extractAuraControlText,
    controlKind: _auraControlKind,
    extractFieldLabel: _extractAuraInputFieldLabel,
    logCollector: logCollector,
  ).withMaterialUi();

  static bool _isAuraInteractiveElement(Element element) =>
      switch (element.widget) {
        AuraPressable() ||
        AuraIconButton() ||
        AuraCheckbox() ||
        AuraCheckboxListTile() ||
        AuraSwitch() ||
        AuraRadioListTile<Object?>() ||
        AuraSlider() ||
        AuraFloatingActionButton() => true,
        _ => false,
      };

  static bool _shouldStopAtAuraControl(Element element) =>
      switch (element.widget) {
        AuraCheckbox() ||
        AuraCheckboxListTile() ||
        AuraIconButton() ||
        AuraPressable() ||
        AuraSwitch() ||
        AuraRadioListTile<Object?>() ||
        AuraSlider() ||
        AuraFloatingActionButton() => true,
        _ => false,
      };

  static String? _extractAuraControlText(Element element) {
    final widget = element.widget;

    if (widget case AuraSlider(
      :final semanticLabel,
      :final value,
      :final valueFormatter,
    )) {
      return _sliderText(semanticLabel, value, valueFormatter);
    }

    return _extractAuraSemanticLabel(widget) ??
        switch (widget) {
          AuraIconButton(:final tooltip) => _nonEmpty(tooltip),
          AuraFloatingActionButton(:final text) => _nonEmpty(text),
          _ => null,
        };
  }

  static String? _extractAuraSemanticLabel(Widget widget) => switch (widget) {
    AuraPressable(:final semanticLabel) ||
    AuraCheckbox(:final semanticLabel) ||
    AuraCheckboxListTile(:final semanticLabel) ||
    AuraSwitch(:final semanticLabel) ||
    AuraRadioListTile<Object?>(:final semanticLabel) ||
    AuraIconButton(:final semanticLabel) ||
    AuraFloatingActionButton(:final semanticLabel) => _nonEmpty(semanticLabel),
    _ => null,
  };

  static MarionetteControlKind? _auraControlKind(Element element) =>
      switch (element.widget) {
        AuraCheckbox() ||
        AuraCheckboxListTile() ||
        AuraSwitch() => MarionetteControlKind.toggle,
        AuraRadioListTile<Object?>() => MarionetteControlKind.radio,
        _ => null,
      };

  static bool _isAuraInputField(Widget widget) =>
      widget is TextField ||
      widget is TextFormField ||
      widget is FormField<String>;

  static String? _extractAuraInputFieldLabel(Element element) {
    if (!_isAuraInputField(element.widget)) return null;

    String? label;
    element.visitAncestorElements((ancestor) {
      if (ancestor.widget case AuraInput(:final semanticLabel)) {
        label = _nonEmpty(semanticLabel);

        return false;
      }

      return true;
    });

    return label;
  }

  static String? _sliderText(
    String? semanticLabel,
    double value,
    String Function(double value)? valueFormatter,
  ) {
    final label = _nonEmpty(semanticLabel);
    final formattedValue =
        _nonEmpty(valueFormatter?.call(value)) ?? value.toString();

    return label == null ? formattedValue : '$label: $formattedValue';
  }

  static String? _nonEmpty(String? value) {
    final normalized = value?.trim();

    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
