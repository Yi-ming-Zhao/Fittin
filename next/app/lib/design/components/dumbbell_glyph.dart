/// A dumbbell (1.6 `dumbbell_weight_preview.dart`): a knurled handle between two hex
/// heads, with "22.5 kg · per dumbbell" under it.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../theme_scope.dart';
import '../tokens.dart';

class DumbbellGlyph extends StatelessWidget {
  const DumbbellGlyph({super.key, required this.weight, required this.unit, this.perHand = true});

  /// Already formatted: "22.5".
  final String weight;
  final String unit;
  final bool perHand;

  @override
  Widget build(BuildContext context) {
    final design = context.design;
    final t = design.tokens;
    final type = design.type;
    final s = Strings(design.language);
    final what = s.t(perHand ? 'perDumbbell' : 'combinedLoad');
    return Semantics(
      image: true,
      label: '$weight $unit, $what',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 64,
            child: Center(
              child: SizedBox(
                width: 200,
                height: 64,
                child: CustomPaint(painter: _DumbbellPainter(t)),
              ),
            ),
          ),
          const SizedBox(height: Space.x2),
          Text(
            type.eyebrowText('$weight $unit · $what'),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: type.eyebrow.copyWith(fontFeatures: type.numInline.fontFeatures),
          ),
        ],
      ),
    );
  }
}

class _DumbbellPainter extends CustomPainter {
  _DumbbellPainter(this.t);

  final FittinTheme t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: size.width * .55, height: 12),
        const Radius.circular(5),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.fgMuted, t.fg, t.fgMuted],
        ).createShader(Rect.fromLTWH(0, center.dy - 6, size.width, 12)),
    );
    final knurl = Paint()
      ..color = t.bg.withValues(alpha: .3)
      ..strokeWidth = 1;
    for (var i = -5; i <= 5; i++) {
      canvas.drawLine(
        Offset(center.dx + i * 5, center.dy - 4),
        Offset(center.dx + i * 5 - 3, center.dy + 4),
        knurl,
      );
    }
    for (final x in [size.width * .25, size.width * .75]) {
      final path = Path();
      for (var i = 0; i < 6; i++) {
        final angle = math.pi / 3 * i + math.pi / 6;
        final point = Offset(x + math.cos(angle) * 26, center.dy + math.sin(angle) * 28);
        i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [t.surfaceHi, t.surface],
          ).createShader(path.getBounds()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = t.fgMuted
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(Offset(x, center.dy), 13, Paint()..color = t.accent.withValues(alpha: .16));
      canvas.drawCircle(Offset(x, center.dy), 5, Paint()..color = t.accent);
    }
  }

  @override
  bool shouldRepaint(_DumbbellPainter old) => !identical(old.t, t);
}
