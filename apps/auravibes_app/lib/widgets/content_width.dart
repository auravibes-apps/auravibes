import 'dart:math' as math;

import 'package:auravibes_ui/ui.dart';
import 'package:material_ui/material_ui.dart';

const _maxContentWidth = 760.0;

/// Caps and centers [child] on desktop density. Touch density is unchanged.
///
/// Scroll views inside do not scroll from the side margins. Pad the scroll
/// view with [sideInset] where that matters.
class const ContentWidth({required final Widget child, super.key})
    extends StatelessWidget {
  /// Side inset that centers content in [width] on desktop density.
  static double sideInset(BuildContext context, double width) =>
      context.auraTheme.interactionSizes.isCompact
      ? math.max(0, (width - _maxContentWidth) / 2)
      : 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Padding(
      padding: .symmetric(horizontal: sideInset(context, constraints.maxWidth)),
      child: child,
    ),
  );
}
