/// Shows the first of its children that fits the width on one line, else the last: for
/// copy that has a shorter form on narrow screens ("▲ 5 kg in 30 days" → "▲ 5 kg · 30 d")
/// instead of a ragged wrap or an ellipsis. Unlike a LayoutBuilder it answers intrinsic
/// sizes, so it works inside an IntrinsicHeight (cards side by side of equal height).
library;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

class FirstFit extends MultiChildRenderObjectWidget {
  const FirstFit({super.key, required super.children});

  @override
  RenderFirstFit createRenderObject(BuildContext context) => RenderFirstFit();
}

class _FirstFitData extends ContainerBoxParentData<RenderBox> {}

class RenderFirstFit extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FirstFitData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FirstFitData> {
  RenderBox? _shown;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FirstFitData) child.parentData = _FirstFitData();
  }

  /// The first child whose one-line width is at most [width], else the last.
  RenderBox? _pick(double width) {
    var child = firstChild;
    while (child != null) {
      final next = childAfter(child);
      if (next == null || child.getMaxIntrinsicWidth(double.infinity) <= width) return child;
      child = next;
    }
    return null;
  }

  @override
  double computeMinIntrinsicWidth(double height) => lastChild?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) => firstChild?.getMaxIntrinsicWidth(height) ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) => _pick(width)?.getMinIntrinsicHeight(width) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) => _pick(width)?.getMaxIntrinsicHeight(width) ?? 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = _pick(constraints.maxWidth);
    if (child == null) return constraints.smallest;
    return constraints.constrain(child.getDryLayout(constraints.loosen()));
  }

  @override
  void performLayout() {
    _shown = _pick(constraints.maxWidth);
    var child = firstChild;
    while (child != null) {
      // Every child is laid out (a render box must be before it is painted or asked
      // about), but only the chosen one is painted, hit and read out.
      child.layout(constraints.loosen(), parentUsesSize: child == _shown);
      child = childAfter(child);
    }
    size = constraints.constrain(_shown?.size ?? Size.zero);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = _shown;
    if (child != null) context.paintChild(child, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = _shown;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: Offset.zero,
      position: position,
      hitTest: (result, transformed) => child.hitTest(result, position: transformed),
    );
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    final child = _shown;
    if (child != null) visitor(child);
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _shown?.getDistanceToActualBaseline(baseline);
}
