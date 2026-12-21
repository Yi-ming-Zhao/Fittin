/// A change: ▲ up in `success`, ▼ down in `danger`, = unchanged in `fgMuted`, then the
/// amount and, quieter, what it is measured over ("in 30 days") (1.6 `FittinDelta`).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';

enum Trend { up, down, flat }

class Delta extends StatelessWidget {
  const Delta(this.trend, this.amount, {super.key, this.over, this.goodWhenDown = false});

  final Trend trend;

  /// "5 kg", "2 reps", "3 %".
  final String amount;

  /// "in 30 days", "vs last week".
  final String? over;

  /// For things that are better lower (bodyweight on a cut, rest time).
  final bool goodWhenDown;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final good = goodWhenDown ? Trend.down : Trend.up;
    final bad = goodWhenDown ? Trend.up : Trend.down;
    final color = trend == good
        ? t.success
        : trend == bad
        ? t.danger
        : t.fgMuted;
    final style = type.label.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
      fontFeatures: type.numInline.fontFeatures,
    );
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      label:
          '${switch (trend) {
            Trend.up => '+',
            Trend.down => '−',
            Trend.flat => '±',
          }}$amount${over == null ? '' : ' $over'}',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 5),
                child: CustomPaint(
                  size: Size(8 * scale, 7 * scale),
                  painter: _TrendGlyph(trend, color),
                ),
              ),
            ),
            TextSpan(text: amount, style: style),
            if (over != null)
              TextSpan(
                text: ' $over',
                style: type.label.copyWith(color: t.fgMuted),
              ),
          ],
        ),
        // In a narrow stat card "in 30 days" goes to a second line rather than being cut.
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _TrendGlyph extends CustomPainter {
  _TrendGlyph(this.trend, this.color);

  final Trend trend;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width, h = size.height;
    switch (trend) {
      case Trend.up:
        canvas.drawPath(
          Path()
            ..moveTo(w / 2, 0)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close(),
          paint,
        );
      case Trend.down:
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(w, 0)
            ..lineTo(w / 2, h)
            ..close(),
          paint,
        );
      case Trend.flat:
        final bar = h * 0.2;
        canvas.drawRect(Rect.fromLTWH(0, h * 0.18, w, bar), paint);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.62, w, bar), paint);
    }
  }

  @override
  bool shouldRepaint(_TrendGlyph old) => old.trend != trend || old.color != color;
}
