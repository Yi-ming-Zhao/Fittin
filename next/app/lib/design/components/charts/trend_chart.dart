/// A value that jumps from day to day, and where it goes: the days as quiet dots, their
/// average as one line in the accent. A finger on the chart reads off a day.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme_scope.dart';
import '../../tokens.dart';
import '../../typography.dart';
import '../glass.dart';

@immutable
class TrendPoint {
  const TrendPoint({required this.at, required this.value, required this.average});

  /// Milliseconds since 1970.
  final double at;
  final double value;
  final double average;
}

class TrendChart extends StatefulWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.axisText,
    required this.dateText,
    required this.readout,
    required this.semanticsLabel,
    this.height = 184,
  });

  /// Oldest first, at least one.
  final List<TrendPoint> points;

  /// A number on the value axis.
  final String Function(double value) axisText;

  /// A date on the time axis.
  final String Function(double at) dateText;

  /// What the finger reads off: two short lines.
  final (String, String) Function(TrendPoint point) readout;
  final String semanticsLabel;
  final double height;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> with SingleTickerProviderStateMixin {
  late final _draw = AnimationController(vsync: this, duration: Motion.route);
  int? _at;
  bool _began = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_began) return;
    _began = true;
    Motion.off(context) ? _draw.value = 1 : _draw.forward();
  }

  @override
  void didUpdateWidget(TrendChart old) {
    super.didUpdateWidget(old);
    if (old.points.length != widget.points.length ||
        old.points.first.at != widget.points.first.at) {
      _at = null;
      Motion.off(context) ? _draw.value = 1 : _draw.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  void _read(_Frame frame, double x) {
    var nearest = 0;
    for (var i = 1; i < widget.points.length; i++) {
      if ((frame.x(widget.points[i].at) - x).abs() <
          (frame.x(widget.points[nearest].at) - x).abs()) {
        nearest = i;
      }
    }
    if (nearest == _at) return;
    HapticFeedback.selectionClick();
    setState(() => _at = nearest);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final scaler = MediaQuery.textScalerOf(context);
    final label = type.eyebrow.copyWith(letterSpacing: 0, color: t.fgMuted, fontFeatures: tabular);
    TextPainter text(String value) => TextPainter(
      text: TextSpan(text: value, style: label),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();

    final scale = ValueScale.of([
      for (final point in widget.points) ...[point.value, point.average],
    ]);
    final values = [for (final tick in scale.ticks) (tick, text(widget.axisText(tick)))];
    return Semantics(
      label: widget.semanticsLabel,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: widget.height * scaler.scale(1).clamp(1, 1.2),
          child: LayoutBuilder(
            builder: (context, box) {
              final left = values.map((v) => v.$2.width).reduce(math.max) + 10;
              final below = values.first.$2.height + 8;
              final frame = _Frame(
                area: Rect.fromLTRB(left, 8, box.maxWidth - 6, box.maxHeight - below),
                scale: scale,
                from: widget.points.first.at,
                to: widget.points.last.at,
              );
              final read = _at == null ? null : widget.points[_at!];
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (down) => _read(frame, down.localPosition.dx),
                      onHorizontalDragStart: (drag) => _read(frame, drag.localPosition.dx),
                      onHorizontalDragUpdate: (drag) => _read(frame, drag.localPosition.dx),
                      child: MouseRegion(
                        onHover: (hover) => _read(frame, hover.localPosition.dx),
                        onExit: (_) => setState(() => _at = null),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _TrendPainter(
                              points: widget.points,
                              frame: frame,
                              values: values,
                              dates: _dates(frame, text),
                              selected: _at,
                              theme: t,
                              drawn: CurvedAnimation(parent: _draw, curve: Motion.enter),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (read != null)
                    _Readout(frame: frame, point: read, lines: widget.readout(read)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// The first and the last day, and the middle when there is room for it.
  List<(double, TextPainter)> _dates(_Frame frame, TextPainter Function(String) text) {
    final first = text(widget.dateText(frame.from));
    if (frame.from == frame.to) return [(frame.area.center.dx, first)];
    final last = text(widget.dateText(frame.to));
    final middleAt = (frame.from + frame.to) / 2;
    final middle = text(widget.dateText(middleAt));
    final marks = [
      (frame.area.left + first.width / 2, first),
      (frame.area.center.dx, middle),
      (frame.area.right - last.width / 2, last),
    ];
    final free = frame.area.width - first.width - middle.width - last.width;
    final long = frame.to - frame.from > 4 * Duration.millisecondsPerDay;
    return [marks[0], if (free > 48 && long) marks[1], if (free > -middle.width + 12) marks[2]];
  }
}

/// Round numbers around some values, three or four of them.
@immutable
class ValueScale {
  const ValueScale(this.low, this.high, this.ticks);

  factory ValueScale.of(List<double> values) {
    var low = values.reduce(math.min), high = values.reduce(math.max);
    // A line of one height stands in the middle.
    if (high - low < 1) {
      final middle = (low + high) / 2;
      (low, high) = (middle - 0.5, middle + 0.5);
    }
    final rough = (high - low) / 3;
    final size = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
    final step = [1.0, 2.0, 5.0, 10.0].map((n) => n * size).firstWhere((n) => n >= rough);
    final first = (low / step).floor(), last = (high / step).ceil();
    return ValueScale(first * step, last * step, [for (var n = first; n <= last; n++) n * step]);
  }

  final double low, high;
  final List<double> ticks;
}

/// Where things are on the paper.
@immutable
class _Frame {
  const _Frame({required this.area, required this.scale, required this.from, required this.to});

  final Rect area;
  final ValueScale scale;
  final double from, to;

  double x(double at) =>
      from == to ? area.center.dx : area.left + (at - from) / (to - from) * area.width;

  double y(double value) =>
      area.bottom - (value - scale.low) / (scale.high - scale.low) * area.height;
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.frame,
    required this.values,
    required this.dates,
    required this.selected,
    required this.theme,
    required this.drawn,
  }) : super(repaint: drawn);

  final List<TrendPoint> points;
  final _Frame frame;
  final List<(double, TextPainter)> values;
  final List<(double, TextPainter)> dates;
  final int? selected;
  final FittinTheme theme;
  final Animation<double> drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final area = frame.area;
    final grid = Paint()
      ..color = theme.chartGrid
      ..strokeWidth = 0.75;
    for (final (value, text) in values) {
      final y = frame.y(value);
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), grid);
      text.paint(canvas, Offset(area.left - 10 - text.width, y - text.height / 2));
    }
    for (final (x, text) in dates) {
      text.paint(canvas, Offset(x - text.width / 2, area.bottom + 8));
    }

    // The averages, from left to right as they are drawn.
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, area.left + (area.width + 12) * drawn.value, size.height));
    final places = [for (final p in points) Offset(frame.x(p.at), frame.y(p.average))];
    final line = _smooth(places);
    if (places.length > 1) {
      final fill = Path.from(line)
        ..lineTo(places.last.dx, area.bottom)
        ..lineTo(places.first.dx, area.bottom)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = ui.Gradient.linear(area.topCenter, area.bottomCenter, [
            theme.accent.withValues(alpha: theme.isDark ? 0.16 : 0.12),
            theme.accent.withValues(alpha: 0),
          ]),
      );
    }
    final dot = Paint()..color = theme.fgMuted.withValues(alpha: 0.8);
    final radius = points.length > 120 ? 1.4 : (points.length > 50 ? 1.8 : 2.4);
    for (final point in points) {
      canvas.drawCircle(Offset(frame.x(point.at), frame.y(point.value)), radius, dot);
    }
    if (places.length > 1) {
      canvas.drawPath(
        line,
        Paint()
          ..color = theme.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    _knob(canvas, places.last, 4);
    canvas.restore();

    if (selected case final at?) {
      final x = places[at].dx;
      canvas.drawLine(
        Offset(x, area.top),
        Offset(x, area.bottom),
        Paint()
          ..color = theme.chartSelection
          ..strokeWidth = 1,
      );
      canvas.drawCircle(
        Offset(x, frame.y(points[at].value)),
        radius + 1.6,
        Paint()..color = theme.fg,
      );
      _knob(canvas, places[at], 5);
    }
  }

  void _knob(Canvas canvas, Offset at, double radius) {
    canvas
      ..drawCircle(at, radius + 2, Paint()..color = theme.bg)
      ..drawCircle(at, radius, Paint()..color = theme.accent);
  }

  /// A line through all places that never swings past them (monotone cubic).
  static Path _smooth(List<Offset> places) {
    final path = Path()..moveTo(places.first.dx, places.first.dy);
    final n = places.length;
    if (n < 3) {
      for (final place in places.skip(1)) {
        path.lineTo(place.dx, place.dy);
      }
      return path;
    }
    final slopes = [
      for (var i = 0; i < n - 1; i++)
        (places[i + 1].dy - places[i].dy) / math.max(places[i + 1].dx - places[i].dx, 1e-6),
    ];
    final tangents = [
      slopes.first,
      for (var i = 1; i < n - 1; i++)
        slopes[i - 1] * slopes[i] <= 0
            ? 0.0
            : 2 * slopes[i - 1] * slopes[i] / (slopes[i - 1] + slopes[i]),
      slopes.last,
    ];
    for (var i = 0; i < n - 1; i++) {
      final a = places[i], b = places[i + 1];
      final third = (b.dx - a.dx) / 3;
      path.cubicTo(
        a.dx + third,
        a.dy + tangents[i] * third,
        b.dx - third,
        b.dy - tangents[i + 1] * third,
        b.dx,
        b.dy,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.points != points ||
      old.selected != selected ||
      old.theme != theme ||
      old.frame.area != frame.area;
}

/// What the finger points at, above it and never off the chart.
class _Readout extends StatelessWidget {
  const _Readout({required this.frame, required this.point, required this.lines});

  final _Frame frame;
  final TrendPoint point;
  final (String, String) lines;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _Beside(
            Offset(frame.x(point.at), frame.y(math.max(point.value, point.average))),
          ),
          child: GlassSurface(
            frosted: false,
            borderRadius: BorderRadius.circular(Radii.inner),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lines.$1, style: type.numInline.copyWith(fontSize: 14, height: 18 / 14)),
                  Text(lines.$2, style: type.eyebrow.copyWith(letterSpacing: 0, color: t.fgMuted)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Beside extends SingleChildLayoutDelegate {
  const _Beside(this.at);

  final Offset at;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints box) => box.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final right = math.max(0.0, size.width - child.width);
    final x = (at.dx - child.width / 2).clamp(0.0, right).toDouble();
    final above = at.dy - child.height - 14;
    return Offset(x, above >= -8.0 ? above : at.dy + 16);
  }

  @override
  bool shouldRelayout(_Beside old) => old.at != at;
}

/// What the dots and the line are, for under the chart.
class TrendLegend extends StatelessWidget {
  const TrendLegend({super.key, required this.dots, required this.line});

  final String dots;
  final String line;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.type.eyebrow.copyWith(letterSpacing: 0, color: t.fgMuted);
    Widget entry(Widget mark, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: style)),
      ],
    );
    return Wrap(
      spacing: Space.x4,
      runSpacing: Space.x1,
      children: [
        entry(
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: t.fgMuted, shape: BoxShape.circle),
          ),
          dots,
        ),
        entry(
          Container(
            width: 14,
            height: 2,
            decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(1)),
          ),
          line,
        ),
      ],
    );
  }
}
