/// What an exercise is loaded with, as a fine-line drawing in the style of the icons: so a
/// list can be read by its left edge. Material has only one icon for all of it.
library;

import 'dart:math' as math;

import 'package:fittin_api/fittin_api.dart';
import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import '../tokens.dart';

class EquipmentGlyph extends StatelessWidget {
  const EquipmentGlyph(this.kind, {super.key, this.size = 22, this.color});

  /// Null: nobody said what it is.
  final EquipmentKind? kind;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(kind, color ?? context.tokens.fgDim),
    ),
  );
}

/// The glyph in a hairline circle, at the start of a row.
class EquipmentDisc extends StatelessWidget {
  const EquipmentDisc(this.kind, {super.key, this.size = 40, this.selected = false});

  final EquipmentKind? kind;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? t.accentDim : null,
        border: Border.all(
          color: selected ? t.accent.withValues(alpha: 0.45) : t.border,
          width: hairline(context),
        ),
      ),
      child: EquipmentGlyph(kind, size: size * 0.55, color: selected ? t.accent : t.fgDim),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.kind, this.color);

  final EquipmentKind? kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn in a box of 24.
    canvas.scale(size.width / 24, size.height / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void stroke(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), line);
    void box(double l, double t, double r, double b, [double radius = 1.2]) =>
        canvas.drawRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)), line);
    switch (kind) {
      case EquipmentKindBarbell():
        stroke(1.2, 12, 4, 12);
        stroke(20, 12, 22.8, 12);
        box(4, 8.4, 5.6, 15.6, 0.8);
        box(5.8, 5, 8, 19, 1);
        stroke(8, 12, 16, 12);
        box(16, 5, 18.2, 19, 1);
        box(18.4, 8.4, 20, 15.6, 0.8);
      case EquipmentKindDumbbell():
        canvas
          ..save()
          ..translate(12, 12)
          ..rotate(-math.pi / 4)
          ..translate(-12, -12);
        box(3.2, 8.2, 5.4, 15.8, 1);
        box(5.6, 6.6, 8.6, 17.4, 1.2);
        stroke(8.6, 12, 15.4, 12);
        box(15.4, 6.6, 18.4, 17.4, 1.2);
        box(18.6, 8.2, 20.8, 15.8, 1);
        canvas.restore();
      case EquipmentKindKettlebell():
        canvas
          ..drawArc(
            Rect.fromCircle(center: const Offset(12, 14.6), radius: 6.6),
            -0.72,
            4.58,
            false,
            line,
          )
          ..drawPath(
            Path()
              ..moveTo(7.05, 10.2)
              ..lineTo(8.3, 4.8)
              ..quadraticBezierTo(8.6, 3.2, 10.2, 3.2)
              ..lineTo(13.8, 3.2)
              ..quadraticBezierTo(15.4, 3.2, 15.7, 4.8)
              ..lineTo(16.95, 10.2),
            line,
          );
        stroke(8.2, 9.2, 15.8, 9.2);
      case EquipmentKindCable():
        stroke(4, 2.8, 20, 2.8);
        canvas.drawCircle(const Offset(12, 6.2), 2.6, line);
        stroke(14.6, 6.4, 14.6, 15);
        canvas.drawPath(
          Path()
            ..moveTo(14.6, 15)
            ..lineTo(10.2, 20.6)
            ..lineTo(19, 20.6)
            ..close(),
          line,
        );
      case EquipmentKindMachine():
        stroke(5, 2.8, 5, 21.2);
        stroke(19, 2.8, 19, 21.2);
        stroke(5, 2.8, 19, 2.8);
        stroke(12, 2.8, 12, 8);
        box(7.6, 8, 16.4, 11.2, 0.8);
        box(7.6, 13, 16.4, 16.2, 0.8);
        box(7.6, 18, 16.4, 21.2, 0.8);
      case EquipmentKindBodyweight():
        canvas
          ..drawCircle(const Offset(12, 6.6), 2.3, line)
          ..drawPath(
            Path()
              ..moveTo(4.6, 3.4)
              ..lineTo(8.4, 10.8)
              ..lineTo(15.6, 10.8)
              ..lineTo(19.4, 3.4),
            line,
          )
          ..drawPath(
            Path()
              ..moveTo(8.8, 10.8)
              ..lineTo(9.4, 16)
              ..lineTo(8.4, 21.4)
              ..moveTo(15.2, 10.8)
              ..lineTo(14.6, 16)
              ..lineTo(15.6, 21.4)
              ..moveTo(9.4, 16)
              ..lineTo(14.6, 16),
            line,
          );
      case EquipmentKindBand():
        canvas.drawPath(
          Path()
            ..moveTo(12, 12)
            ..cubicTo(8.6, 6.4, 2.6, 6, 2.6, 12)
            ..cubicTo(2.6, 18, 8.6, 17.6, 12, 12)
            ..cubicTo(15.4, 6.4, 21.4, 6, 21.4, 12)
            ..cubicTo(21.4, 18, 15.4, 17.6, 12, 12),
          line,
        );
      case EquipmentKindMixed() || null:
        canvas.drawCircle(const Offset(8.6, 8.6), 5.2, line);
        box(10.8, 10.8, 20.6, 20.6, 1.8);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.kind != kind || old.color != color;
}
