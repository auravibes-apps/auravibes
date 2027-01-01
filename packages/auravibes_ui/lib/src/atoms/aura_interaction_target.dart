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
      _RenderInteractionTarget(_targetSize(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderInteractionTarget).targetSize = _targetSize(
      context,
    );
  }

  double _targetSize(BuildContext context) =>
      context.auraTheme.interactionSizes.minimumTargetSize;
}

class _RenderInteractionTarget extends RenderShiftedBox {
  new(this._targetSize) : super(null);

  double _targetSize;

  double get targetSize => _targetSize;

  set targetSize(double value) {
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
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizeFor(constraints, child?.getDryLayout(constraints) ?? .zero);

  @override
  void performLayout() {
    final content = child;
    content?.layout(constraints, parentUsesSize: true);
    final contentSize = content?.size ?? .zero;
    size = _sizeFor(constraints, contentSize);
    final parentData = content?.parentData;
    if (parentData is BoxParentData) {
      parentData.offset = Alignment.center.alongOffset(
        size - contentSize as Offset,
      );
    }
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final content = child;
    if (content == null || !size.contains(position)) return false;

    final center = content.size.center(.zero);

    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (result, _) => content.hitTest(result, position: center),
    );
  }

  Size _sizeFor(BoxConstraints constraints, Size content) =>
      constraints.constrain(
        .new(
          math.max(content.width, _targetSize),
          math.max(content.height, _targetSize),
        ),
      );
}

/// Reports the tap area as the accessibility bounds of a control drawn smaller
/// than it. Use only inside a surface that forwards taps from that area.
class AuraSemanticTarget extends SingleChildRenderObjectWidget {
  /// Creates a single semantic node at least as tall as the tap area.
  const new({required Widget super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSemanticTarget(
        context.auraTheme.interactionSizes.minimumTargetSize,
      );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSemanticTarget).targetSize =
        context.auraTheme.interactionSizes.minimumTargetSize;
  }
}

class _RenderSemanticTarget extends RenderProxyBox {
  new(this._targetSize);

  double _targetSize;

  double get targetSize => _targetSize;

  set targetSize(double value) {
    if (value == _targetSize) return;
    _targetSize = value;
    markNeedsSemanticsUpdate();
  }

  @override
  Rect get semanticBounds => .fromCenter(
    center: size.center(.zero),
    width: math.max(size.width, _targetSize),
    height: math.max(size.height, _targetSize),
  );

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..isMergingSemanticsOfDescendants = true;
  }
}
