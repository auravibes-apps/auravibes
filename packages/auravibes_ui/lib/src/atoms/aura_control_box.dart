import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:flutter/widgets.dart';

/// Gives a child at least the drawn control size.
class AuraControlBox extends StatelessWidget {
  /// Creates a box at least as large as a drawn control.
  const new({required this.child, super.key});

  /// The drawn control.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = context.auraTheme.interactionSizes.controlSize;

    return ConstrainedBox(
      constraints: .new(minWidth: size, minHeight: size),
      child: child,
    );
  }
}
