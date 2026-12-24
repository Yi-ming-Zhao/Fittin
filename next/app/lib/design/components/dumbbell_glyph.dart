/// A dumbbell (1.6 `dumbbell_weight_preview.dart`): a knurled handle between two hex
/// heads, with "22.5 kg · per dumbbell" under it.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../palettes.dart';
import '../theme_scope.dart';
import '../tokens.dart';

class DumbbellGlyph extends StatelessWidget {
  const DumbbellGlyph({
    super.key,
    required this.weight,
    required this.unit,
    this.perHand = true,
    this.large = false,
  });

  /// Already formatted: "22.5".
  final String weight;
  final String unit;
  final bool perHand;

  /// A third bigger, where there is room (a warm-up card).
  final bool large;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final what = s.t(perHand ? 'perDumbbell' : 'combinedLoad');
    final scale = large ? 1.4 : 1.0;
    return Semantics(
      image: true,
      label: '$weight $unit, $what',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 64 * scale,
            child: Center(
              child: SizedBox(
                width: 156 * scale,
                height: 64 * scale,
                child: CustomPaint(
                  painter: _DumbbellPainter(
                    // Engraved on the heads, except on the smallest phones.
                    label: MediaQuery.sizeOf(context).width >= 320 ? weight : null,
                    scale: scale,
                    labelStyle: type.numberAt(11, weight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.x2),
          Text(
            what,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: type.label.copyWith(color: t.fgMuted),
          ),
        ],
      ),
    );
  }
}

/// A rubber hex dumbbell from the side, of the same materials as the barbell: a steel
/// handle with the shaft's knurling, two dark heads with the plates' bevel. A hexagon lying
/// on a face shows three of its faces from the side: the middle one as high as the two
/// others together.
class _DumbbellPainter extends CustomPainter {
  _DumbbellPainter({required this.label, required this.labelStyle, required this.scale});

  final String? label;
  final TextStyle labelStyle;
  final double scale;

  static const _white = OlympicEquipmentPalette.labelLight;
  static const _dark = OlympicEquipmentPalette.labelDark;
  static const _rubber = OlympicEquipmentPalette.plate2_5;

  static const _headW = 46.0, _headH = 60.0, _cut = 6.0;
  static const _handleH = 12.0, _ringW = 5.0, _ringH = 24.0;

  @override
  void paint(Canvas canvas, Size all) {
    canvas.scale(scale);
    final size = all / scale;
    final mid = Offset(size.width / 2, size.height / 2 - 1);
    final left = Rect.fromLTWH(1, mid.dy - _headH / 2, _headW, _headH);
    final right = Rect.fromLTWH(size.width - 1 - _headW, mid.dy - _headH / 2, _headW, _headH);
    _handle(
      canvas,
      Rect.fromLTRB(left.right - 4, mid.dy - _handleH / 2, right.left + 4, mid.dy + _handleH / 2),
    );
    for (final x in [left.right + _ringW / 2 - 1, right.left - _ringW / 2 + 1]) {
      final ring = Rect.fromCenter(center: Offset(x, mid.dy), width: _ringW, height: _ringH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(ring, const Radius.circular(1.5)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              OlympicEquipmentPalette.shaftMid,
              OlympicEquipmentPalette.sleeveLight,
              OlympicEquipmentPalette.sleeveDark,
            ],
          ).createShader(ring),
      );
    }
    _head(canvas, left);
    _head(canvas, right);
  }

  void _handle(Canvas canvas, Rect rect) {
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            OlympicEquipmentPalette.shaftDark,
            OlympicEquipmentPalette.shaftLight,
            OlympicEquipmentPalette.shaftDark,
          ],
        ).createShader(rect),
    );
    // Knurling: two crossing sets of fine lines.
    canvas.save();
    canvas.clipRect(rect.deflate(1));
    final line = Paint()
      ..color = _dark.withValues(alpha: 0.28)
      ..strokeWidth = 0.7;
    for (var x = rect.left - rect.height; x < rect.right + rect.height; x += 3.2) {
      canvas.drawLine(Offset(x, rect.top), Offset(x + rect.height, rect.bottom), line);
      canvas.drawLine(Offset(x + rect.height, rect.top), Offset(x, rect.bottom), line);
    }
    canvas.restore();
  }

  void _head(Canvas canvas, Rect rect) {
    final path = Path()
      ..moveTo(rect.left + _cut, rect.top)
      ..lineTo(rect.right - _cut, rect.top)
      ..lineTo(rect.right, rect.top + _cut)
      ..lineTo(rect.right, rect.bottom - _cut)
      ..lineTo(rect.right - _cut, rect.bottom)
      ..lineTo(rect.left + _cut, rect.bottom)
      ..lineTo(rect.left, rect.bottom - _cut)
      ..lineTo(rect.left, rect.top + _cut)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(0, 2)),
      Paint()
        ..color = _dark.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    canvas.save();
    canvas.clipPath(path);
    final upper = rect.top + rect.height / 4, lower = rect.bottom - rect.height / 4;
    void face(double top, double bottom, Color from, Color to) {
      final part = Rect.fromLTRB(rect.left, top, rect.right, bottom);
      canvas.drawRect(
        part,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [from, to],
          ).createShader(part),
      );
    }

    face(rect.top, upper, Color.lerp(_rubber, _white, 0.26)!, Color.lerp(_rubber, _white, 0.15)!);
    face(upper, lower, Color.lerp(_rubber, _white, 0.09)!, _rubber);
    face(lower, rect.bottom, Color.lerp(_rubber, _dark, 0.3)!, Color.lerp(_rubber, _dark, 0.6)!);
    // The edges between the faces catch the light, as on the plates.
    canvas.drawRect(
      Rect.fromLTWH(rect.left, upper - 0.4, rect.width, 0.8),
      Paint()..color = _white.withValues(alpha: 0.24),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, lower - 0.4, rect.width, 0.8),
      Paint()..color = _white.withValues(alpha: 0.1),
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = _white.withValues(alpha: 0.2),
    );
    final label = this.label;
    if (label == null) return;
    // Engraved: a light lower edge under a slightly dimmed number.
    void text(Offset by, Color color) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: labelStyle.copyWith(color: color, height: 1),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: rect.width - 6);
      painter.paint(canvas, rect.center - Offset(painter.width / 2, painter.height / 2) + by);
      painter.dispose();
    }

    text(const Offset(0, 0.8), _dark.withValues(alpha: 0.8));
    text(Offset.zero, _white.withValues(alpha: 0.86));
  }

  @override
  bool shouldRepaint(_DumbbellPainter old) =>
      old.label != label || old.scale != scale || old.labelStyle != labelStyle;
}
