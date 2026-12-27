/// A line without an axis, the size of a word: which way an exercise goes. The numbers
/// stand beside it.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme_scope.dart';
import 'line_chart.dart';

class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.width = 56, this.height = 24, this.color});

  /// The oldest first. Fewer than two draw nothing.
  final List<double> values;
  final double width, height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: values.length < 2
            ? null
            : CustomPaint(painter: _SparkPainter(values, color ?? t.fgMuted, t.accent, t.bg)),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.line, this.end, this.ground);

  final List<double> values;
  final Color line, end, ground;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(math.min), high = values.reduce(math.max);
    // Alike values are a flat line in the middle, not noise blown up.
    final span = math.max(high - low, high * 0.03);
    final middle = (high + low) / 2;
    final points = [
      for (final (i, value) in values.indexed)
        Offset(
          3 + (size.width - 6) * i / (values.length - 1),
          size.height / 2 - (value - middle) / span * (size.height - 8),
        ),
    ];
    canvas.drawPath(
      smoothPath(points),
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(points.last, 4, Paint()..color = ground);
    canvas.drawCircle(points.last, 2.5, Paint()..color = end);
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.values != values || old.line != line || old.end != end || old.ground != ground;
}
