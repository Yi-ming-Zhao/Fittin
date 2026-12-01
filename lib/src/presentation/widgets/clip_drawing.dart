import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Store fractions of the video frame, not phone-screen pixels.
class ClipDrawing extends CustomPainter {
  ClipDrawing(this.points, this.color);
  final List<Offset> points;
  final Color color;
  static double? degrees(List<Offset> points, Size size) {
    if (points.length != 3) return null;
    Offset pixel(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    final a = pixel(points.first - points[1]),
        b = pixel(points.last - points[1]);
    if (a.distance * b.distance == 0) return null;
    return math.acos(
          ((a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance)).clamp(
            -1,
            1,
          ),
        ) *
        180 /
        math.pi;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = 3;
    Offset? previous;
    for (final p in points) {
      final next = Offset(p.dx * size.width, p.dy * size.height);
      if (previous != null) canvas.drawLine(previous, next, pen);
      canvas.drawCircle(next, 4, pen);
      previous = next;
    }
    final angle = degrees(points, size);
    if (angle != null) {
      final label = TextPainter(
        text: TextSpan(
          text: '${angle.toStringAsFixed(1)}°',
          style: TextStyle(
            color: color,
            backgroundColor: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, const Offset(8, 8));
    }
  }

  @override
  bool shouldRepaint(ClipDrawing old) =>
      old.points != points || old.color != color;
}
