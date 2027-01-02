import 'dart:math' as math;

import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Reports the tap area as the accessibility bounds of a control drawn smaller
/// than it. Use only inside a surface that forwards taps from that area.
class AuraSemanticTarget extends SingleChildRenderObjectWidget {
  /// Creates a single semantic node at least as tall as the tap area.
  const new({required Widget super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSemanticTarget()
        ..resize(context.auraTheme.interactionSizes.minimumTargetSize);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSemanticTarget).resize(
      context.auraTheme.interactionSizes.minimumTargetSize,
    );
  }
}

class _RenderSemanticTarget extends RenderProxyBox {
  double _targetSize = 0;

  @override
  Rect get semanticBounds => .fromCenter(
    center: size.center(.zero),
    width: math.max(size.width, _targetSize),
    height: math.max(size.height, _targetSize),
  );

  void resize(double value) {
    if (value == _targetSize) return;
    _targetSize = value;
    markNeedsSemanticsUpdate();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..isMergingSemanticsOfDescendants = true;
  }
}
