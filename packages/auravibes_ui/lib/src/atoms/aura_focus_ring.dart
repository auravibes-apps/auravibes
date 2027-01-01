import 'package:flutter/widgets.dart';

const _ringWidth = 2.0;

/// Puts the stroke one ring width outside the control edge.
const _ringStrokeAlign = 3.0;

/// Keyboard focus ring for Material buttons, matching `AuraPressable`.
abstract final class AuraFocusRing {
  /// Button side that draws a 2px [color] ring outside the focused control.
  ///
  /// Resolves to null in every other state, so the default side still applies.
  static WidgetStateProperty<BorderSide?> buttonSide(Color color) =>
      WidgetStateProperty.resolveWith(
        (states) => _isKeyboardFocused(states)
            ? BorderSide(
                color: color,
                width: _ringWidth,
                strokeAlign: _ringStrokeAlign,
              )
            : null,
      );

  static bool _isKeyboardFocused(Set<WidgetState> states) =>
      states.contains(WidgetState.focused) &&
      FocusManager.instance.highlightMode == .traditional;
}

/// List tile shape that clips the ink focus fill to a 2px ring.
///
/// Keeps secondary text and icons clear of the fill. The tile's own background
/// still paints in full.
class AuraFocusRingBorder extends RoundedRectangleBorder {
  /// Creates a square ring along the tile edge.
  const new();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..fillType = .evenOdd
    ..addRect(rect)
    ..addRect(rect.deflate(_ringWidth));
}
