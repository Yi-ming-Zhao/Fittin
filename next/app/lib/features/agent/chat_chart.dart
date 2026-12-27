/// The estimated one-rep max of a lift over time, drawn from the log: one line in the
/// accent, a quiet grid, the newest estimate as the number above it. A finger on it reads
/// off a workout.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'agent_strings.dart';

class ChatChartCard extends StatefulWidget {
  const ChatChartCard({super.key, required this.chart});

  final ChatChart chart;

  @override
  State<ChatChartCard> createState() => _ChatChartCardState();
}

class _ChatChartCardState extends State<ChatChartCard> {
  int? _at;

  ChatChart get chart => widget.chart;

  @override
  Widget build(BuildContext context) {
    final w = AgentStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final change = chart.change;
    final read = _at == null ? null : chart.points[_at!];
    final trend = change.value > 0
        ? Trend.up
        : change.value < 0
        ? Trend.down
        : Trend.flat;
    return FittinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(w.chartTitle(chart.exercise.name)),
          const SizedBox(height: Space.x2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: BigNum(
                  read == null ? estimateNumber(chart.now) : number(read.value),
                  unit: unitText(chart.unit),
                ),
              ),
              const SizedBox(width: Space.x4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: read == null
                      ? Delta(
                          trend,
                          '${number(change.value.abs())}\u00a0${unitText(change.unit)}',
                          over: w.overWeeks(chart.weeks),
                        )
                      : Text(
                          '${shortDateText(context.s, at(read.at))} · ${w.set(read.done)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x4),
          Semantics(
            label: w.chartLabel(chart),
            image: true,
            child: ExcludeSemantics(
              child: _Plot(
                chart: chart,
                at: _at,
                onRead: (index) {
                  if (index == _at) return;
                  if (index != null) HapticFeedback.selectionClick();
                  setState(() => _at = index);
                },
              ),
            ),
          ),
          const SizedBox(height: Space.x3),
          Text(w.chartFrom(chart.points.length), style: type.label.copyWith(color: t.fgMuted)),
        ],
      ),
    );
  }
}

class _Plot extends StatelessWidget {
  const _Plot({required this.chart, required this.at, required this.onRead});

  final ChatChart chart;
  final int? at;
  final ValueChanged<int?> onRead;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final scaler = MediaQuery.textScalerOf(context);
    final style = context.type.eyebrow.copyWith(
      letterSpacing: 0,
      color: t.chartLabel,
      fontFeatures: tabular,
    );
    TextPainter text(String value) => TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final lines = [for (final line in chart.lines) (line, text(number(line)))];
    final points = chart.points;
    final first = text(shortDateText(s, _day(points.first.at)));
    final last = text(shortDateText(s, _day(points.last.at)));
    return SizedBox(
      height: 150 * scaler.scale(1).clamp(1, 1.2),
      child: LayoutBuilder(
        builder: (context, box) {
          final left = lines.map((line) => line.$2.width).reduce(math.max) + 10;
          final area = Rect.fromLTRB(
            left,
            lines.first.$2.height / 2,
            box.maxWidth - 6,
            box.maxHeight - first.height - 8,
          );
          final frame = _Frame(area, chart);
          int nearest(double x) {
            var best = 0;
            for (var i = 1; i < points.length; i++) {
              if ((frame.x(points[i].at) - x).abs() < (frame.x(points[best].at) - x).abs()) {
                best = i;
              }
            }
            return best;
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (down) => onRead(nearest(down.localPosition.dx)),
            onHorizontalDragUpdate: (drag) => onRead(nearest(drag.localPosition.dx)),
            onHorizontalDragEnd: (_) => onRead(null),
            child: CustomPaint(
              size: box.biggest,
              painter: _PlotPainter(
                frame: frame,
                lines: lines,
                first: first,
                last: last,
                at: at,
                line: t.accent,
                grid: t.chartGrid,
                ground: t.bg,
                hairline: hairline(context),
              ),
            ),
          );
        },
      ),
    );
  }

  static DateTime _day(double ms) => _date(ms);
}

DateTime _date(double ms) => DateTime.fromMillisecondsSinceEpoch(ms.round());

/// Where a time and a value are on the picture.
class _Frame {
  _Frame(this.area, this.chart);

  final Rect area;
  final ChatChart chart;

  double get _from => chart.points.first.at;
  double get _to => chart.points.last.at;

  double x(double at) =>
      area.left + (_to == _from ? 0.5 : (at - _from) / (_to - _from)) * area.width;

  double y(double value) =>
      area.bottom -
      (value - chart.lines.first) / (chart.lines.last - chart.lines.first) * area.height;

  Offset point(ChartPoint point) => Offset(x(point.at), y(point.value));
}

class _PlotPainter extends CustomPainter {
  _PlotPainter({
    required this.frame,
    required this.lines,
    required this.first,
    required this.last,
    required this.at,
    required this.line,
    required this.grid,
    required this.ground,
    required this.hairline,
  });

  final _Frame frame;
  final List<(double, TextPainter)> lines;
  final TextPainter first;
  final TextPainter last;
  final int? at;
  final Color line;
  final Color grid;
  final Color ground;
  final double hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final area = frame.area;
    final rule = Paint()
      ..color = grid
      ..strokeWidth = hairline;
    for (final (value, text) in lines) {
      final y = frame.y(value);
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), rule);
      text.paint(canvas, Offset(area.left - 10 - text.width, y - text.height / 2));
    }
    first.paint(canvas, Offset(area.left, size.height - first.height));
    last.paint(canvas, Offset(area.right - last.width, size.height - last.height));

    final points = [for (final point in frame.chart.points) frame.point(point)];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    final under = Path.from(path)
      ..lineTo(points.last.dx, area.bottom)
      ..lineTo(points.first.dx, area.bottom)
      ..close();
    canvas.drawPath(
      under,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.16), line.withValues(alpha: 0)],
        ).createShader(area),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    // Every workout while they are few; the newest, or the one under the finger, always.
    final marked = at ?? points.length - 1;
    if (points.length <= 14) {
      for (final point in points) {
        canvas
          ..drawCircle(point, 3.5, Paint()..color = ground)
          ..drawCircle(point, 2.5, Paint()..color = line);
      }
    }
    if (at != null) {
      canvas.drawLine(
        Offset(points[marked].dx, area.top),
        Offset(points[marked].dx, area.bottom),
        Paint()
          ..color = line.withValues(alpha: 0.4)
          ..strokeWidth = 1,
      );
    }
    canvas
      ..drawCircle(points[marked], 7, Paint()..color = ground)
      ..drawCircle(points[marked], 5, Paint()..color = line);
  }

  @override
  bool shouldRepaint(_PlotPainter old) =>
      old.at != at || old.frame.chart != frame.chart || old.line != line || old.ground != ground;
}
