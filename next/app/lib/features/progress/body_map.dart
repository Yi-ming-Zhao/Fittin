/// The body with the work of each muscle in its colour (1.6 anatomy map): front, back and
/// side beside each other, or one of them large.
library;

import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../bridge/core.dart';
import '../../design/design.dart';
import 'body_shapes.dart';
import 'progress_widgets.dart';

class BodyMap extends StatelessWidget {
  const BodyMap({
    super.key,
    required this.shares,
    required this.words,
    required this.large,
    required this.onLarge,
    required this.onMuscle,
  });

  /// How much each trained muscle got, as a share of the one with the most.
  final Map<Muscle, double> shares;

  /// The same in words for a screen reader: "4.5 sets".
  final Map<Muscle, String> words;

  /// The view that fills the card; null shows all three.
  final BodySide? large;
  final ValueChanged<BodySide?> onLarge;
  final ValueChanged<Muscle> onMuscle;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    String name(BodySide side) => switch (side) {
      BodySide.front => w.front,
      BodySide.back => w.back,
      BodySide.side => w.side,
    };
    final one = large;
    if (one != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 420,
            child: _Body(side: one, shares: shares, words: words, onMuscle: onMuscle),
          ),
          Center(
            child: TextAction(
              key: const Key('all-views'),
              label: w.allViews,
              onPressed: () => onLarge(null),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        for (final side in BodySide.values)
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: 252,
                  width: double.infinity,
                  child: _Body(side: side, shares: shares, words: words, onMuscle: onMuscle),
                ),
                TextAction(
                  key: Key('view-${side.name}'),
                  label: name(side),
                  onPressed: () => onLarge(side),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.side,
    required this.shares,
    required this.words,
    required this.onMuscle,
  });

  final BodySide side;
  final Map<Muscle, double> shares;
  final Map<Muscle, String> words;
  final ValueChanged<Muscle> onMuscle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => GestureDetector(
      key: Key('body-${side.name}'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: (tap) {
        final region = BodyShapes.regionAt(side, tap.localPosition, box.biggest);
        if (region == null) return;
        HapticFeedback.selectionClick();
        onMuscle(region.muscle);
      },
      child: CustomPaint(
        size: box.biggest,
        painter: _BodyPainter(
          side: side,
          shares: shares,
          tokens: context.tokens,
          label: (muscle) => context.w.muscle(muscle),
          words: words,
          none: context.w.notTrained,
          onMuscle: onMuscle,
        ),
      ),
    ),
  );
}

/// How strong a muscle's colour is. The same scale as the legend.
Color loadColor(FittinTheme t, double share) =>
    Color.lerp(t.loadLow, t.loadHigh, share)!.withValues(alpha: 0.45 + share * 0.5);

class _BodyPainter extends CustomPainter {
  const _BodyPainter({
    required this.side,
    required this.shares,
    required this.tokens,
    required this.label,
    required this.words,
    required this.none,
    required this.onMuscle,
  });

  final BodySide side;
  final Map<Muscle, double> shares;
  final FittinTheme tokens;
  final String Function(Muscle) label;
  final Map<Muscle, String> words;
  final String none;
  final ValueChanged<Muscle> onMuscle;

  @override
  void paint(Canvas canvas, Size size) {
    final t = tokens;
    final fit = BodyFit(size);
    canvas
      ..save()
      ..translate(fit.offset.dx, fit.offset.dy)
      ..scale(fit.scale);
    Paint line(double width, [double alpha = 1]) => Paint()
      ..color = t.anatomyStroke.withValues(alpha: t.anatomyStroke.a * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width / fit.scale;
    final body = BodyShapes.bodyPath(side);
    canvas
      ..drawPath(body, Paint()..color = t.anatomyBase)
      ..drawPath(body, line(1.1));
    for (final region in BodyShapes.regions(side)) {
      final share = shares[region.muscle] ?? 0;
      canvas
        ..drawPath(
          region.path,
          Paint()..color = share > 0 ? loadColor(t, share) : t.anatomyInactive,
        )
        ..drawPath(region.path, line(0.7, share > 0 ? 0.8 : 0.42))
        ..save()
        ..clipPath(region.path);
      // Fine fibres give the shapes some depth.
      final bounds = region.path.getBounds();
      for (var y = bounds.top + 4; y < bounds.bottom; y += 6) {
        canvas.drawPath(
          Path()
            ..moveTo(bounds.left, y + 3)
            ..quadraticBezierTo(bounds.center.dx, y - 3, bounds.right, y + 2),
          line(0.4, 0.16),
        );
      }
      canvas.restore();
    }
    if (side != BodySide.side) {
      final fine = line(0.7, 0.58);
      canvas.drawLine(const Offset(60, 46), const Offset(60, 148), fine);
      for (final x in [44.0, 76.0]) {
        canvas
          ..drawArc(
            Rect.fromCenter(center: Offset(x, 231), width: 10, height: 9),
            0,
            math.pi,
            false,
            fine,
          )
          ..drawLine(Offset(x, 278), Offset(x, 300), fine);
      }
    }
    canvas.restore();
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final fit = BodyFit(size);
    return [
      for (final region in BodyShapes.regions(side))
        CustomPainterSemantics(
          key: ValueKey('${side.name}-${region.id}'),
          rect: fit.toCanvas(region.path.getBounds()).inflate(3),
          properties: SemanticsProperties(
            label: label(region.muscle),
            value: words[region.muscle] ?? none,
            button: true,
            textDirection: TextDirection.ltr,
            onTap: () => onMuscle(region.muscle),
          ),
        ),
    ];
  };

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.side != side || old.shares != shares || old.tokens != tokens;

  @override
  bool shouldRebuildSemantics(_BodyPainter old) =>
      old.side != side || old.words != words || old.none != none;
}

/// "Less ▒▒▓▓██ More".
class LoadLegend extends StatelessWidget {
  const LoadLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final style = context.type.label.copyWith(fontSize: 12, height: 16 / 12, color: t.fgMuted);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(w.less, style: style),
        const SizedBox(width: Space.x2),
        Container(
          width: 72,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.pill),
            gradient: LinearGradient(
              colors: [
                for (final share in [0.05, 0.35, 0.7, 1.0]) loadColor(t, share),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.x2),
        Text(w.more, style: style),
      ],
    );
  }
}
