/// A change: ▲ up in `success`, ▼ down in `danger`, = unchanged in `fgMuted`, then the
/// amount and, quieter, what it is measured over ("in 30 days") (1.6 `FittinDelta`).
/// Always one line, or the measure on a line of its own (see [FirstFit]).
library;

import 'package:material_ui/material_ui.dart';

import '../theme_scope.dart';
import 'first_fit.dart';

enum Trend { up, down, flat }

class Delta extends StatelessWidget {
  const Delta(
    this.trend,
    this.amount, {
    super.key,
    this.over,
    this.overShort,
    this.goodWhenDown = false,
    this.neutral = false,
  });

  final Trend trend;

  /// "5 kg", "2 reps", "3 %".
  final String amount;

  /// "in 30 days", "vs last week".
  final String? over;

  /// The same, shorter, for narrow cards: "30 d" ("▲ 5 kg · 30 d").
  final String? overShort;

  /// For things that are better lower (rest time).
  final bool goodWhenDown;

  /// Neither good nor bad (bodyweight): arrow and number in `fgDim`.
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final good = goodWhenDown ? Trend.down : Trend.up;
    final bad = goodWhenDown ? Trend.up : Trend.down;
    final color = neutral
        ? t.fgDim
        : trend == good
        ? t.success
        : trend == bad
        ? t.danger
        : t.fgMuted;
    final style = type.label.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
      fontFeatures: type.numInline.fontFeatures,
    );
    final quiet = type.label.copyWith(color: t.fgMuted);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    Widget line(String? after) => Text.rich(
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
          if (after != null) TextSpan(text: after, style: quiet),
        ],
      ),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    );
    // One line when it fits; else the short form; else what it is measured over goes,
    // whole, to a line of its own. Never a ragged wrap.
    return Semantics(
      label:
          '${switch (trend) {
            Trend.up => '+',
            Trend.down => '−',
            Trend.flat => '±',
          }}$amount${over == null ? '' : ' $over'}',
      excludeSemantics: true,
      child: over == null
          ? line(null)
          : FirstFit(
              children: [
                line(' $over'),
                if (overShort != null) line(' · $overShort'),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    line(null),
                    Text(over!, maxLines: 1, overflow: TextOverflow.ellipsis, style: quiet),
                  ],
                ),
              ],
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
