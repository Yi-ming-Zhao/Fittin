/// Amounts of weeks side by side (DESIGN.md §5): thin bars from zero, one of them chosen.
/// The chosen one is the accent's and its numbers stand outside the chart, where there is
/// room for them.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme_scope.dart';
import '../../tokens.dart';
import 'chart_scale.dart';

@immutable
class ChartBar {
  const ChartBar({required this.value, required this.label, required this.semanticsLabel});

  final double value;

  /// Under the bar, where there is room: "22 Dec", "W9".
  final String label;

  /// "Week from 22 December: 41 hard sets".
  final String semanticsLabel;
}

class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.bars,
    required this.chosen,
    required this.onChosen,
    this.unit,
    this.height = 180,
  });

  final List<ChartBar> bars;
  final int chosen;
  final ValueChanged<int> onChosen;
  final String? unit;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final scaler = MediaQuery.textScalerOf(context);
    final axis = type.label.copyWith(
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w400,
      color: t.fgMuted,
      fontFeatures: type.numInline.fontFeatures,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final painter = _BarPainter(
          bars: bars,
          chosen: chosen,
          unit: unit,
          tokens: t,
          axis: axis,
          scaler: scaler,
        );
        final size = Size(box.maxWidth, height * math.max(1, scaler.scale(1) * 0.9));
        final plot = painter.plotOf(size);
        void choose(double dx) {
          final at = ((dx - plot.left) / plot.width * bars.length).floor();
          final index = at.clamp(0, bars.length - 1);
          if (index == chosen) return;
          HapticFeedback.selectionClick();
          onChosen(index);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (tap) => choose(tap.localPosition.dx),
          onHorizontalDragUpdate: (drag) => choose(drag.localPosition.dx),
          child: SizedBox.fromSize(
            size: size,
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: painter)),
                // One node per bar for a screen reader, a full column to touch.
                for (final (i, bar) in bars.indexed)
                  Positioned(
                    left: plot.left + plot.width * i / bars.length,
                    width: plot.width / bars.length,
                    top: 0,
                    bottom: 0,
                    child: Semantics(
                      button: true,
                      selected: i == chosen,
                      label: bar.semanticsLabel,
                      onTap: () => onChosen(i),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.bars,
    required this.chosen,
    required this.unit,
    required this.tokens,
    required this.axis,
    required this.scaler,
  }) : scale = NiceScale.around(bars.map((bar) => bar.value), lines: 4, fromZero: true);

  final List<ChartBar> bars;
  final int chosen;
  final String? unit;
  final FittinTheme tokens;
  final TextStyle axis;
  final TextScaler scaler;
  final NiceScale scale;

  TextPainter _lay(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();

  Rect plotOf(Size size) {
    var wide = 0.0, line = 0.0;
    for (final tick in scale.ticks) {
      final text = _lay(tickText(tick), axis);
      wide = math.max(wide, text.width);
      line = text.height;
      text.dispose();
    }
    return Rect.fromLTRB(
      wide + 8,
      unit == null ? line / 2 : line + 8,
      size.width,
      size.height - line - 8,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = tokens, plot = plotOf(size);
    void text(String text, TextStyle style, Offset at, {bool right = false, bool middle = false}) {
      final laid = _lay(text, style);
      laid.paint(canvas, at - Offset(right ? laid.width : 0, middle ? laid.height / 2 : 0));
      laid.dispose();
    }

    if (unit != null) text(unit!, axis, Offset(plot.left - 8, 0), right: true);
    for (final tick in scale.ticks) {
      final y = plot.bottom - plot.height * scale.share(tick);
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        Paint()
          ..color = tick == 0 ? t.border : t.chartGrid
          ..strokeWidth = 1,
      );
      text(tickText(tick), axis, Offset(plot.left - 8, y), right: true, middle: true);
    }
    final slot = plot.width / bars.length;
    final width = math.min(22.0, slot * 0.62);
    // Every label when they fit, else every second, third, ...; always that of the chosen bar.
    final widest = bars
        .map((bar) {
          final laid = _lay(bar.label, axis);
          final width = laid.width;
          laid.dispose();
          return width;
        })
        .reduce(math.max);
    final every = math.max(1, ((widest + 10) / slot).ceil());
    for (final (i, bar) in bars.indexed) {
      final centre = plot.left + slot * (i + 0.5);
      final tall = plot.height * scale.share(bar.value);
      final on = i == chosen;
      if (bar.value > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(
              centre - width / 2,
              plot.bottom - math.max(2, tall),
              centre + width / 2,
              plot.bottom,
            ),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
          Paint()..color = on ? t.accent : t.accent.withValues(alpha: t.isDark ? 0.34 : 0.30),
        );
      }
      final far = (i - chosen).abs();
      if (on || (far % every == 0 && far > 0)) {
        final laid = _lay(bar.label, on ? axis.copyWith(color: t.fg) : axis);
        final x = (centre - laid.width / 2).clamp(plot.left, plot.right - laid.width);
        laid.paint(canvas, Offset(x, plot.bottom + 8));
        laid.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.bars != bars ||
      old.chosen != chosen ||
      old.unit != unit ||
      old.scaler != scaler ||
      !identical(old.tokens, tokens);
}
