/// The parts of a main page on a wide screen: two columns of the width of a phone next to
/// each other, instead of cards that are stretched. On a phone they are one column, the left
/// one first; it is also read in that order.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

class TwoColumns extends StatelessWidget {
  const TwoColumns({super.key, required this.left, required this.right});

  final List<Widget> left, right;

  /// From this width on there are two columns.
  static const double from = 840;
  static const double gap = Space.x6;

  /// Both columns with what is between them.
  static const double widest = Space.column * 2 + gap;

  static bool of(BuildContext context) => MediaQuery.sizeOf(context).width >= from;

  /// The space above the first block of the right column: none where it stands at the top.
  static double above(BuildContext context, double space) => of(context) ? 0 : space;

  /// How wide a column is.
  static double column(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final room = width - 2 * Space.side(width);
    return math.min(Space.column, of(context) ? (room - gap) / 2 : room);
  }

  @override
  Widget build(BuildContext context) {
    if (!of(context)) return _Column([...left, ...right]);
    final width = column(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, side) in [left, right].indexed) ...[
          if (i > 0) const SizedBox(width: gap),
          // A screen reader and the Tab key go down one column before the other.
          SizedBox(
            width: width,
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              child: FocusTraversalGroup(child: _Column(side)),
            ),
          ),
        ],
      ],
    );
  }
}

/// What stands above two columns and is as wide as one: a choice between pages.
class OneColumn extends StatelessWidget {
  const OneColumn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TwoColumns.of(context)
      ? Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: TwoColumns.column(context), child: child),
        )
      : child;
}

class _Column extends StatelessWidget {
  const _Column(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
}
