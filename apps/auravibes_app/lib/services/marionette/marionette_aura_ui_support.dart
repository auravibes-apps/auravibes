import 'package:auravibes_ui/ui.dart';
import 'package:flutter/widgets.dart' show Element;
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_material/marionette_material.dart';
import 'package:material_ui/material_ui.dart' show TextField, TextFormField;

/// Builds Marionette configuration with Aura and Material UI support.
MarionetteConfiguration createAuraMarionetteConfiguration({
  required PrintLogCollector logCollector,
}) => MarionetteConfiguration.new(
  logCollector: logCollector,
  isInteractiveElement: _isAuraInteractiveElement,
  shouldStopTraversalAtElement: _shouldStopAtAuraControl,
  extractText: _extractAuraControlText,
  controlKind: _auraControlKind,
  extractFieldLabel: _extractAuraInputFieldLabel,
).withMaterialUi();

bool _isAuraInteractiveElement(Element element) => switch (element.widget) {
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

bool _shouldStopAtAuraControl(Element element) => switch (element.widget) {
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

String? _extractAuraControlText(Element element) => switch (element.widget) {
  AuraPressable(:final semanticLabel) => _nonEmpty(semanticLabel),
  AuraCheckbox(:final semanticLabel) => _nonEmpty(semanticLabel),
  AuraCheckboxListTile(:final semanticLabel) => _nonEmpty(semanticLabel),
  AuraSwitch(:final semanticLabel) => _nonEmpty(semanticLabel),
  AuraRadioListTile<Object?>(:final semanticLabel) => _nonEmpty(semanticLabel),
  AuraIconButton(:final semanticLabel, :final tooltip) =>
    _nonEmpty(semanticLabel) ?? _nonEmpty(tooltip),
  AuraSlider(:final semanticLabel, :final value, :final valueFormatter) =>
    _sliderText(semanticLabel, value, valueFormatter),
  AuraFloatingActionButton(:final semanticLabel, :final text) =>
    _nonEmpty(semanticLabel) ?? _nonEmpty(text),
  _ => null,
};

MarionetteControlKind? _auraControlKind(Element element) =>
    switch (element.widget) {
      AuraCheckbox() ||
      AuraCheckboxListTile() ||
      AuraSwitch() => MarionetteControlKind.toggle,
      AuraRadioListTile<Object?>() => MarionetteControlKind.radio,
      _ => null,
    };

String? _extractAuraInputFieldLabel(Element element) {
  if (element.widget is! TextField && element.widget is! TextFormField) {
    return null;
  }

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

String? _sliderText(
  String? semanticLabel,
  double value,
  String Function(double value)? valueFormatter,
) {
  final label = _nonEmpty(semanticLabel);
  final formattedValue =
      _nonEmpty(valueFormatter?.call(value)) ?? value.toString();

  return label == null ? formattedValue : '$label: $formattedValue';
}

String? _nonEmpty(String? value) {
  final normalized = value?.trim();

  return normalized == null || normalized.isEmpty ? null : normalized;
}
