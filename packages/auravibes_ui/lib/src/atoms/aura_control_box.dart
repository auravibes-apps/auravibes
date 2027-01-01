import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:flutter/widgets.dart';

/// Gives a child at least the drawn control size.
class const AuraControlBox({
  /// The drawn control.
  required final Widget child,

  /// Identifies the widget.
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = context.auraTheme.interactionSizes.controlSize;

    return ConstrainedBox(
      constraints: .new(minWidth: size, minHeight: size),
      child: child,
    );
  }
}
