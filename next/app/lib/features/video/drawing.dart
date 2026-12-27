/// A line or an angle over the picture of a video.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../bridge/core.dart';
import '../../design/design.dart';

/// Points are shares of the picture, so a drawing fits it at any size.
class ClipDrawing extends StatelessWidget {
  const ClipDrawing({super.key, required this.points, this.angle, this.handles = false});

  final List<ClipPoint> points;

  /// In degrees, as the core measured it.
  final double? angle;

  /// The points can be moved: they are shown larger.
  final bool handles;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _DrawingPainter(
        points: points,
        angle: angle,
        handles: handles,
        ink: context.tokens.accent,
        edge: context.tokens.bgDeep,
        words: context.type.numInline.copyWith(color: context.tokens.fg, fontSize: 17),
      ),
    ),
  );
}

class _DrawingPainter extends CustomPainter {
  const _DrawingPainter({
    required this.points,
    required this.angle,
    required this.handles,
    required this.ink,
    required this.edge,
    required this.words,
  });

  final List<ClipPoint> points;
  final double? angle;
  final bool handles;
  final Color ink, edge;
  final TextStyle words;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final at = [for (final point in points) Offset(point.x * size.width, point.y * size.height)];
    final path = Path()..addPolygon(at, false);
    if (at.length == 3) {
      final a = (at[0] - at[1]).direction, b = (at[2] - at[1]).direction;
      var sweep = b - a;
      if (sweep > pi) sweep -= 2 * pi;
      if (sweep < -pi) sweep += 2 * pi;
      final reach = min(24.0, min((at[0] - at[1]).distance, (at[2] - at[1]).distance));
      path.addArc(Rect.fromCircle(center: at[1], radius: reach), a, sweep);
    }
    // A dark edge first, so that it is seen on a light picture too.
    for (final (color, width) in [(edge, 6.0), (ink, 3.0)]) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    for (final point in at) {
      canvas
        ..drawCircle(point, handles ? 9 : 5, Paint()..color = edge)
        ..drawCircle(point, handles ? 7 : 3.5, Paint()..color = ink);
    }
    if (angle case final angle? when at.length == 3) {
      final text = TextPainter(
        text: TextSpan(text: '${angle.toStringAsFixed(0)}°', style: words),
        textDirection: TextDirection.ltr,
      )..layout();
      // On the side away from the two legs, and inside of the picture.
      final away = at[1] * 2 - (at[0] + at[2]) / 2;
      final out = away - at[1];
      final middle = at[1] + (out.distance < 1 ? const Offset(0, 1) : out / out.distance) * 38;
      final box = Size(text.width + 16, text.height + 6);
      final corner = Offset(
        (middle.dx - box.width / 2).clamp(4, max(4, size.width - box.width - 4)),
        (middle.dy - box.height / 2).clamp(4, max(4, size.height - box.height - 4)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(corner & box, const Radius.circular(Radii.inner)),
        Paint()..color = edge.withValues(alpha: 0.82),
      );
      text
        ..paint(canvas, corner + const Offset(8, 3))
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(_DrawingPainter old) =>
      old.points != points ||
      (old.angle, old.handles, old.ink, old.edge) != (angle, handles, ink, edge);
}
