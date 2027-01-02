import 'dart:math' as math;

import 'package:auravibes_ui/ui.dart';
import 'package:material_ui/material_ui.dart';

// Wide enough that list rows inside still reach DesignBreakpoints.md (768).
const double _maxContentWidth = DesignLayout.contentMaxWidth;

/// Caps and centers [child] on wide layouts.
///
/// Scroll views inside do not scroll from the side margins. Pad the scroll
/// view with [sideInset] where that matters.
class const ContentWidth({required final Widget child, super.key})
    extends StatelessWidget {
  /// Side inset that centers content in [width].
  static double sideInset(double width) =>
      math.max(0, (width - _maxContentWidth) / 2);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Padding(
      padding: .symmetric(horizontal: sideInset(constraints.maxWidth)),
      child: child,
    ),
  );
}
