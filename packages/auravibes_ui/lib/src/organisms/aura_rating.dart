import 'package:auravibes_ui/src/atoms/aura_focus_ring.dart';
import 'package:auravibes_ui/src/atoms/aura_interaction_scope.dart';
import 'package:auravibes_ui/src/atoms/aura_interaction_target.dart';
import 'package:auravibes_ui/src/tokens/aura_theme.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';

/// A controlled integer rating input.
class AuraRating extends StatelessWidget {
  /// Creates a rating input.
  const new({
    required this.value,
    required this.onChanged,
    super.key,
    this.max = 5,
    this.label,
    this.semanticValue,
  }) : assert(max > 0, 'max must be positive');

  /// Selected rating from zero through [max].
  final int value;

  /// Called after a user selects a rating.
  final ValueChanged<int>? onChanged;

  /// Largest selectable rating.
  final int max;

  /// Accessible label.
  final String? label;

  /// Optional caller-formatted rating value.
  final String? semanticValue;

  @override
  Widget build(BuildContext context) => _AuraRatingSemantics(
    max: max,
    selected: value.clamp(0, max),
    enabled:
        AuraInteractionScope.of(context).allowsValueChanges &&
        onChanged != null,
    callback: onChanged,
    label: label,
    semanticValue: semanticValue,
    color: context.auraColors.warning,
  );
}

class const _AuraRatingSemantics({
  required final int max,
  required final int selected,
  required final bool enabled,
  required final ValueChanged<int>? callback,
  required final String? label,
  required final String? semanticValue,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    child: _AuraRatingStars(
      max: max,
      selected: selected,
      enabled: enabled,
      callback: callback,
      color: color,
    ),
    label: label,
    value: semanticValue ?? '$selected/$max',
  );
}

class const _AuraRatingStars({
  required final int max,
  required final int selected,
  required final bool enabled,
  required final ValueChanged<int>? callback,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    children: [
      for (var index = 1; index <= max; index++)
        _AuraRatingStar(
          index: index,
          selected: index <= selected,
          enabled: enabled,
          callback: callback,
          color: color,
        ),
    ],
  );
}

class const _AuraRatingStar({
  required final int index,
  required final bool selected,
  required final bool enabled,
  required final ValueChanged<int>? callback,
  required final Color color,
}) extends StatelessWidget {
  VoidCallback? get _onPressed =>
      switch ((enabled: enabled, callback: callback)) {
        (enabled: true, callback: final callback?) => () => callback(index),
        _ => null,
      };

  @override
  Widget build(BuildContext context) => AuraInteractionTarget(
    child: IconButton(
      onPressed: _onPressed,
      tooltip: '$index',
      style: .new(side: AuraFocusRing.buttonSide(context.auraColors.primary)),
      icon: Icon(selected ? Icons.star : Icons.star_border, color: color),
    ),
  );
}
