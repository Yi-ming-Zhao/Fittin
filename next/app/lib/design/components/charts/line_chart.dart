/// Values over time (DESIGN.md §5): a smooth line on hairlines, the axis in words, and a tap
/// or a drag for the point under the finger, whose values stand in a small glass card. The
/// line never swings beyond its points, so it shows no value that was not there.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme_scope.dart';
import '../../tokens.dart';
import '../glass.dart';
import '../pressable.dart';
import 'chart_scale.dart';

/// One line: a value for each of the chart's dates.
@immutable
class ChartLine {
  const ChartLine({required this.values, this.label, this.color});

  /// As many as the chart has dates; null where there is none.
  final List<double?> values;

  /// At the right end of the line, when the chart has more than one.
  final String? label;

  /// `chartSeries` in order when it is not given; the first line is the accent's.
  final Color? color;
}

/// What the card over a chosen point says.
@immutable
class ChartNote {
  const ChartNote({required this.value, this.unit, required this.lines, this.others = const []});

  /// The number in large, and its unit.
  final String value;
  final String? unit;

  /// Under it: the date, the set.
  final List<String> lines;

  /// The values of the chart's other lines at this point, in their order.
  final List<String> others;
}

class LineChart extends StatefulWidget {
  const LineChart({
    super.key,
    required this.dates,
    required this.lines,
    required this.note,
    required this.dateText,
    required this.semanticsLabel,
    this.unit,
    this.height = 200,
    this.marks = const {},
    this.onOpen,
    this.openLabel,
    this.scrub = true,
  }) : assert(lines.length > 0);

  /// The oldest first.
  final List<DateTime> dates;
  final List<ChartLine> lines;
  final ChartNote Function(int index) note;

  /// A date under the axis: "26 Oct".
  final String Function(DateTime date) dateText;

  /// Over the axis: "kg".
  final String? unit;
  final double height;

  /// Points that stand out with a ring (records).
  final Set<int> marks;

  /// A tap on the card opens what the point comes from.
  final ValueChanged<int>? onOpen;
  final String? openLabel;

  /// A drag sideways moves along the line. Off where a swipe turns the page: there only a
  /// tap chooses.
  final bool scrub;

  final String semanticsLabel;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart> with SingleTickerProviderStateMixin {
  int? _chosen;
  late final _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.off(context)) {
      _draw.value = 1;
    } else if (!_draw.isCompleted) {
      _draw.forward();
    }
  }

  @override
  void didUpdateWidget(LineChart old) {
    super.didUpdateWidget(old);
    if (old.dates.length != widget.dates.length ||
        (_chosen != null && old.dates[_chosen!] != widget.dates[_chosen!])) {
      _chosen = null;
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  void _choose(int? index) {
    if (index == _chosen) return;
    if (index != null) HapticFeedback.selectionClick();
    setState(() => _chosen = index);
  }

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
    final colors = [
      for (final (i, line) in widget.lines.indexed)
        line.color ?? (i == 0 ? t.accent : t.chartSeries[i % t.chartSeries.length]),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final layout = _Layout(
          widget,
          Size(box.maxWidth, widget.height * math.max(1, scaler.scale(1) * 0.9)),
          axis,
          scaler,
        );
        final chosen = _chosen;
        // A screen reader steps through the points; it starts at the newest one.
        final newest = widget.dates.length - 1;
        final after = math.min(newest, (chosen ?? newest - 1) + 1);
        final before = math.max(0, (chosen ?? newest + 1) - 1);
        return Semantics(
          container: true,
          label: widget.semanticsLabel,
          value: chosen == null ? null : _noteText(widget.note(chosen)),
          increasedValue: chosen == null ? null : _noteText(widget.note(after)),
          decreasedValue: chosen == null ? null : _noteText(widget.note(before)),
          onIncrease: () => _choose(after),
          onDecrease: () => _choose(before),
          child: SizedBox(
            height: layout.size.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (tap) {
                      final near = layout.nearest(tap.localPosition.dx);
                      _choose(near == chosen ? null : near);
                    },
                    onHorizontalDragUpdate: !widget.scrub
                        ? null
                        : (drag) => _choose(layout.nearest(drag.localPosition.dx)),
                    onLongPressMoveUpdate: widget.scrub
                        ? null
                        : (drag) => _choose(layout.nearest(drag.localPosition.dx)),
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _draw,
                        builder: (context, _) => CustomPaint(
                          painter: _LinePainter(
                            layout: layout,
                            tokens: t,
                            colors: colors,
                            axis: axis,
                            scaler: scaler,
                            chosen: chosen,
                            drawn: Motion.enter.transform(_draw.value),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (chosen != null)
                  _Note(
                    note: widget.note(chosen),
                    others: [
                      for (final (i, value) in widget.note(chosen).others.indexed)
                        (colors[i + 1], widget.lines[i + 1].label ?? '', value),
                    ],
                    at: layout.x(chosen),
                    width: layout.size.width,
                    openLabel: widget.openLabel,
                    onOpen: widget.onOpen == null ? null : () => widget.onOpen!(chosen),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _noteText(ChartNote note) =>
      ['${note.value}${note.unit == null ? '' : ' ${note.unit}'}', ...note.lines].join(', ');
}

/// Where everything stands.
class _Layout {
  _Layout(this.chart, this.size, TextStyle axis, TextScaler scaler) {
    final all = chart.lines.expand((line) => line.values).nonNulls;
    scale = NiceScale.around(all, lines: size.height < 170 ? 3 : 4);
    final wide = scale.ticks
        .map((tick) => _measure(tickText(tick), axis, scaler).width)
        .reduce(math.max);
    final line = _measure('0', axis, scaler).height;
    final ends = chart.lines.length < 2
        ? 0.0
        : chart.lines
              .map((line) => _measure(line.label ?? '', axis, scaler).width)
              .reduce(math.max);
    plot = Rect.fromLTRB(
      wide + 10,
      chart.unit == null ? line / 2 : line + 8,
      size.width - (ends == 0 ? 8 : ends + 14),
      size.height - line - 10,
    );
  }

  final LineChart chart;
  final Size size;
  late final NiceScale scale;
  late final Rect plot;

  late final int _first = chart.dates.first.millisecondsSinceEpoch;
  late final int _span = chart.dates.last.millisecondsSinceEpoch - _first;

  /// By the real time between them, so a break looks like one.
  double x(int index) => _span <= 0
      ? plot.center.dx
      : plot.left + plot.width * (chart.dates[index].millisecondsSinceEpoch - _first) / _span;

  double y(double value) => plot.bottom - plot.height * scale.share(value);

  int nearest(double dx) {
    var best = 0;
    for (var i = 1; i < chart.dates.length; i++) {
      if ((x(i) - dx).abs() <= (x(best) - dx).abs()) best = i;
    }
    return best;
  }

  static Size _measure(String text, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final size = painter.size;
    painter.dispose();
    return size;
  }
}

/// A smooth path through [points] that never goes higher or lower than its neighbours
/// (Fritsch and Carlson's monotone cubic).
Path smoothPath(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  final n = points.length;
  if (n < 2) return path;
  final slopes = [
    for (var i = 0; i < n - 1; i++)
      (points[i + 1].dy - points[i].dy) / math.max(0.001, points[i + 1].dx - points[i].dx),
  ];
  final tangents = [
    slopes.first,
    for (var i = 1; i < n - 1; i++)
      slopes[i - 1] * slopes[i] <= 0 ? 0.0 : 2 / (1 / slopes[i - 1] + 1 / slopes[i]),
    slopes.last,
  ];
  for (var i = 0; i < n - 1; i++) {
    final third = (points[i + 1].dx - points[i].dx) / 3;
    path.cubicTo(
      points[i].dx + third,
      points[i].dy + tangents[i] * third,
      points[i + 1].dx - third,
      points[i + 1].dy - tangents[i + 1] * third,
      points[i + 1].dx,
      points[i + 1].dy,
    );
  }
  return path;
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.layout,
    required this.tokens,
    required this.colors,
    required this.axis,
    required this.scaler,
    required this.chosen,
    required this.drawn,
  });

  final _Layout layout;
  final FittinTheme tokens;
  final List<Color> colors;
  final TextStyle axis;
  final TextScaler scaler;
  final int? chosen;

  /// How much of the line is there: it grows from the left once.
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final chart = layout.chart, plot = layout.plot, t = tokens;
    final grid = Paint()
      ..color = t.chartGrid
      ..strokeWidth = 1;
    if (chart.unit case final unit?) {
      _text(canvas, unit, axis, Offset(plot.left - 10, 0), right: true);
    }
    for (final tick in layout.scale.ticks) {
      final y = layout.y(tick);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _text(canvas, tickText(tick), axis, Offset(plot.left - 10, y), right: true, middle: true);
    }
    _dates(canvas);

    final chosen = this.chosen;
    if (chosen != null) {
      final x = layout.x(chosen);
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = t.chartSelection.withValues(alpha: 0.45)
          ..strokeWidth = 1,
      );
    }

    // The first line lies on top.
    for (var i = chart.lines.length - 1; i >= 0; i--) {
      final line = chart.lines[i], color = colors[i];
      final points = [
        for (final (at, value) in line.values.indexed)
          if (value != null) (at, Offset(layout.x(at), layout.y(value))),
      ];
      if (points.isEmpty) continue;
      final offsets = [for (final (_, point) in points) point];
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 0, plot.left + (plot.width + 12) * drawn, size.height));
      if (offsets.length > 1) {
        final path = smoothPath(offsets);
        if (i == 0) {
          final area = Path.from(path)
            ..lineTo(offsets.last.dx, plot.bottom)
            ..lineTo(offsets.first.dx, plot.bottom)
            ..close();
          canvas.drawPath(
            area,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: t.isDark ? 0.16 : 0.12),
                  color.withValues(alpha: 0),
                ],
              ).createShader(plot),
          );
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = i == 0 ? color : color.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = i == 0 ? 2 : 1.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      // Dots only where they stay apart; the last one always, it is what counts now.
      final apart = plot.width / math.max(1, offsets.length - 1) >= 11;
      for (final (at, point) in points) {
        final last = at == points.last.$1;
        if (i > 0 && at != chosen) continue;
        if (at == chosen || last) {
          canvas.drawCircle(point, 6, Paint()..color = t.bg);
          canvas.drawCircle(point, 4, Paint()..color = color);
        } else if (chart.marks.contains(at)) {
          canvas.drawCircle(point, 4.5, Paint()..color = t.bg);
          canvas.drawCircle(
            point,
            3.25,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        } else if (apart) {
          canvas.drawCircle(point, 3.5, Paint()..color = t.bg);
          canvas.drawCircle(point, 2, Paint()..color = color);
        }
      }
      canvas.restore();
      if (chart.lines.length > 1 && line.label != null && drawn > 0.95) {
        _text(
          canvas,
          line.label!,
          axis.copyWith(color: i == 0 ? t.fg : t.fgDim),
          Offset(plot.right + 10, offsets.last.dy),
          middle: true,
        );
      }
    }
  }

  /// As many dates as fit: the first and the last, and one in the middle.
  void _dates(Canvas canvas) {
    final chart = layout.chart, plot = layout.plot;
    final y = plot.bottom + 8;
    final last = chart.dates.length - 1;
    if (layout._span <= 0) {
      _text(
        canvas,
        chart.dateText(chart.dates.first),
        axis,
        Offset(plot.center.dx, y),
        centre: true,
      );
      return;
    }
    final from = chart.dateText(chart.dates.first), to = chart.dateText(chart.dates[last]);
    _text(canvas, from, axis, Offset(plot.left, y));
    if (to != from) _text(canvas, to, axis, Offset(plot.right, y), right: true);
    final middle = chart.dateText(
      DateTime.fromMillisecondsSinceEpoch(layout._first + layout._span ~/ 2),
    );
    final width = _Layout._measure(middle, axis, scaler).width;
    if (width * 5 < plot.width && middle != from && middle != to) {
      _text(canvas, middle, axis, Offset(plot.center.dx, y), centre: true);
    }
  }

  void _text(
    Canvas canvas,
    String text,
    TextStyle style,
    Offset at, {
    bool right = false,
    bool centre = false,
    bool middle = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    painter.paint(
      canvas,
      at -
          Offset(
            right
                ? painter.width
                : centre
                ? painter.width / 2
                : 0,
            middle ? painter.height / 2 : 0,
          ),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.layout.chart != layout.chart ||
      old.layout.size != layout.size ||
      old.chosen != chosen ||
      old.drawn != drawn ||
      old.scaler != scaler ||
      !identical(old.tokens, tokens);
}

/// The card over the chosen point: its number in large, then the date and the set.
class _Note extends StatelessWidget {
  const _Note({
    required this.note,
    required this.others,
    required this.at,
    required this.width,
    this.onOpen,
    this.openLabel,
  });

  final ChartNote note;

  /// The other lines at this date: colour, name and value.
  final List<(Color, String, String)> others;

  /// The x of the point, and the width of the chart.
  final double at, width;
  final VoidCallback? onOpen;
  final String? openLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final quiet = type.label.copyWith(
      fontSize: 12,
      height: 16 / 12,
      color: t.fgDim,
      fontFeatures: type.numInline.fontFeatures,
    );
    final number = type.numberAt(20, color: t.fg);
    final card = GlassSurface(
      frosted: false,
      floating: true,
      borderRadius: BorderRadius.circular(Radii.inner),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: math.min(210, width * 0.62), minHeight: Targets.min),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.x3, Space.x2, Space.x2, Space.x2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: note.value, style: number),
                          if (note.unit != null)
                            TextSpan(text: ' ${note.unit}', style: type.unitFor(number)),
                        ],
                      ),
                      maxLines: 1,
                    ),
                    for (final text in note.lines)
                      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: quiet),
                    for (final (color, name, value) in others)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 10, height: 2, color: color),
                          const SizedBox(width: 6),
                          Text('$name $value', style: quiet),
                        ],
                      ),
                  ],
                ),
              ),
              if (onOpen != null) ...[
                const SizedBox(width: Space.x1),
                Icon(Icons.chevron_right_rounded, size: 20, color: t.fgMuted),
              ] else
                const SizedBox(width: Space.x1),
            ],
          ),
        ),
      ),
    );
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: _BesidePoint(at),
        child: onOpen == null
            ? IgnorePointer(child: card)
            : Pressable(
                key: const Key('chart-note'),
                onTap: onOpen,
                semanticLabel: openLabel,
                pressedScale: 0.98,
                borderRadius: BorderRadius.circular(Radii.inner),
                child: card,
              ),
      ),
    );
  }
}

/// Beside the point, on the side with more room, so that the finger's line stays free.
class _BesidePoint extends SingleChildLayoutDelegate {
  const _BesidePoint(this.at);

  final double at;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final right = at + 12;
    final x = right + child.width <= size.width ? right : at - 12 - child.width;
    return Offset(x.clamp(0, math.max(0, size.width - child.width)), 0);
  }

  @override
  bool shouldRelayout(_BesidePoint old) => old.at != at;
}

/// The place of a chart without anything to draw yet: its lines, and why it is empty.
class EmptyChart extends StatelessWidget {
  const EmptyChart({super.key, required this.text, this.height = 200});

  final String text;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _GridPainter(t.chartGrid),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 260),
            padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
            color: t.bg,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: context.type.label.copyWith(color: t.fgMuted),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = 8 + (size.height - 32) * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}
