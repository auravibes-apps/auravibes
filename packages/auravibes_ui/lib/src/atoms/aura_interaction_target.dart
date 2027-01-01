import 'dart:math' as math;

import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Reserves the minimum tap area around a child without enlarging what it
/// draws.
///
/// Taps in the surrounding space reach the child.
class AuraInteractionTarget extends SingleChildRenderObjectWidget {
  /// Creates a minimum-size interaction target.
  const new({required Widget super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderInteractionTarget()..resize(_targetSize(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderInteractionTarget).resize(_targetSize(context));
  }

  double _targetSize(BuildContext context) =>
      context.auraTheme.interactionSizes.minimumTargetSize;
}

class _RenderInteractionTarget extends RenderShiftedBox {
  new() : super(null);

  double _targetSize = 0;

  void resize(double value) {
    if (value == _targetSize) return;
    _targetSize = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(super.computeMinIntrinsicWidth(height), _targetSize);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(super.computeMaxIntrinsicWidth(height), _targetSize);

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(super.computeMinIntrinsicHeight(width), _targetSize);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(super.computeMaxIntrinsicHeight(width), _targetSize);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _reservedSize(
    constraints,
    child?.getDryLayout(constraints) ?? .zero,
    _targetSize,
  );

  @override
  void performLayout() {
    final content = child;
    content?.layout(constraints, parentUsesSize: true);
    final contentSize = content?.size ?? .zero;
    size = _reservedSize(constraints, contentSize, _targetSize);
    _centerChild(content, size);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final content = child;
    if (content == null || !size.contains(position)) return false;

    return _hitCenter(result, content);
  }
}

Size _reservedSize(BoxConstraints constraints, Size content, double target) =>
    constraints.constrain(
      .new(math.max(content.width, target), math.max(content.height, target)),
    );

void _centerChild(RenderBox? child, Size size) {
  if (child == null) return;
  (child.parentData as BoxParentData?)?.offset = Alignment.center.alongOffset(
    size - child.size as Offset,
  );
}

bool _hitCenter(BoxHitTestResult result, RenderBox content) {
  final center = content.size.center(.zero);

  return result.addWithRawTransform(
    transform: MatrixUtils.forceToPoint(center),
    position: center,
    hitTest: (result, _) => content.hitTest(result, position: center),
  );
}
