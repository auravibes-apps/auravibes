import 'package:auravibes_ui/src/atoms/aura_corner_radius_scope.dart';
import 'package:auravibes_ui/src/atoms/aura_edgy.dart';
import 'package:auravibes_ui/src/atoms/aura_text.dart';
import 'package:auravibes_ui/src/tokens/aura_theme.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';

/// A selectable, scrollable block of display-only code.
class AuraCodeBlock extends StatelessWidget {
  /// Creates a code block.
  const new({required this.code, super.key, this.language, this.semanticLabel});

  /// Literal code to display.
  final String code;

  /// Optional language label; this does not affect highlighting.
  final String? language;

  /// Optional accessible summary.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    child: DecoratedBox(
      decoration: _decoration(context),
      child: _AuraCodeBlockContent(code: code),
    ),
    label: semanticLabel ?? language,
  );

  BoxDecoration _decoration(BuildContext context) => BoxDecoration(
    color: context.auraColors.surfaceVariant,
    borderRadius: BorderRadius.circular(
      AuraCornerRadiusScope.resolve(context, fallback: .md),
    ),
  );
}

class const _AuraCodeBlockContent({required final String code})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraEdgy(
    child: SingleChildScrollView(
      scrollDirection: .horizontal,
      padding: EdgeInsets.all(context.auraTheme.spacing.sm),
      child: AuraText(child: SelectableText(code), style: .code),
    ),
    axis: .horizontal,
  );
}
