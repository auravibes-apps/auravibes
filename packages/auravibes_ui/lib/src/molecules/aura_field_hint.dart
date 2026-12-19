import 'package:auravibes_ui/src/atoms/aura_text.dart';
import 'package:auravibes_ui/src/tokens/design_tokens.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';

/// A customizable field hint component following the Aura design system.
///
/// This hint provides helper text and error messages with consistent
/// typography and styling for field descriptions.
class AuraFieldHint extends StatelessWidget {
  /// Creates a Aura field hint.
  const new({
    super.key,
    this.text,
    this.error,
    this.style,
    this.errorStyle,
    this.semanticLabel,
  });

  /// The hint text to display (shown when there's no error).
  final Widget? text;

  /// The error text to display (takes precedence over hint text).
  final Widget? error;

  /// Optional text style to override the default hint style.
  final AuraTextStyle? style;

  /// Optional text style to override the default error style.
  final AuraTextStyle? errorStyle;

  /// A semantic label for accessibility.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final displayText = error ?? text;

    if (displayText == null) return const SizedBox.shrink();

    return _AuraFieldHintContent(
      displayText: displayText,
      isError: error != null,
      style: style,
      errorStyle: errorStyle,
      semanticLabel: semanticLabel,
    );
  }
}

class const _AuraFieldHintContent({
  required final Widget displayText,
  required final bool isError,
  required final AuraTextStyle? style,
  required final AuraTextStyle? errorStyle,
  required final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraText(
    child: Semantics(child: displayText, label: semanticLabel),
    style: isError
        ? (errorStyle ?? AuraTextStyle.caption)
        : (style ?? AuraTextStyle.caption),
    tint: isError ? AuraTint.error : null,
  );
}
