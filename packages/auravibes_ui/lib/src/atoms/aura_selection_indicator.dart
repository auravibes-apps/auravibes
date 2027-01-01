import 'package:flutter/widgets.dart';

/// Leading-edge bar that marks a selected row without relying on its tint.
abstract final class AuraSelectionIndicator {
  /// Bar that follows the row's corner [radius].
  ///
  /// Paint it as a foreground decoration so it does not change layout.
  static BoxDecoration decoration({
    required Color color,
    required double radius,
  }) => .new(
    border: BorderDirectional(start: .new(color: color, width: 3)),
    borderRadius: BorderRadius.all(.circular(radius)),
  );
}
