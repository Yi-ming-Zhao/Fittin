/// The strength of a lift over time: the estimates of its workouts, or its heaviest singles.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'progress_widgets.dart';

class LiftChart extends StatelessWidget {
  const LiftChart({
    super.key,
    required this.lift,
    this.lifted = false,
    this.points,
    this.repMaxes = false,
    this.marks = const {},
    this.height = 200,
    this.scrub = true,
  });

  final LiftProgress lift;

  /// The heaviest singles instead of the estimates.
  final bool lifted;

  /// The estimates to show; all of [lift] when they are not given.
  final List<StrengthPoint>? points;

  /// The lines for 3 and 5 reps too.
  final bool repMaxes;

  /// The workouts whose points stand out: those with a milestone.
  final Set<String> marks;
  final double height;
  final bool scrub;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = context.w;
    final points = this.points ?? lift.points;
    if (lifted) {
      if (lift.singles.isEmpty) {
        final heaviest = lift.heaviest;
        return EmptyChart(
          height: height,
          text: w.noSingles(heaviest == null ? null : w.done(heaviest.done)),
        );
      }
      final singles = lift.singles;
      return LineChart(
        height: height,
        scrub: scrub,
        dates: [for (final single in singles) at(single.at)],
        lines: [
          ChartLine(values: [for (final single in singles) single.done.weight?.value]),
        ],
        unit: unitText(singles.last.done.weight!.unit),
        dateText: w.day,
        semanticsLabel: w.chartLabel(lift.exercise.name, singles.length),
        openLabel: w.openWorkout,
        onOpen: (i) => openWorkout(context, singles[i].workout),
        note: (i) => ChartNote(
          value: number(singles[i].done.weight!.value),
          unit: unitText(singles[i].done.weight!.unit),
          lines: [dateText(s, singles[i].at)],
        ),
      );
    }
    if (points.isEmpty) return EmptyChart(height: height, text: w.chartEmpty);
    return LineChart(
      height: height,
      scrub: scrub,
      dates: [for (final point in points) at(point.set.at)],
      lines: [
        ChartLine(
          values: [for (final point in points) point.e1rm.value],
          label: repMaxes ? w.rm(1) : null,
        ),
        if (repMaxes) ...[
          ChartLine(values: [for (final point in points) point.three.value], label: w.rm(3)),
          ChartLine(values: [for (final point in points) point.five.value], label: w.rm(5)),
        ],
      ],
      marks: {
        for (final (i, point) in points.indexed)
          if (marks.contains(point.set.workout)) i,
      },
      unit: unitText(points.last.e1rm.unit),
      dateText: w.day,
      semanticsLabel: w.chartLabel(lift.exercise.name, points.length),
      openLabel: w.openWorkout,
      onOpen: (i) => openWorkout(context, points[i].set.workout),
      note: (i) => ChartNote(
        value: estimateNumber(points[i].e1rm),
        unit: unitText(points[i].e1rm.unit),
        lines: ['${w.done(points[i].set.done)} · ${w.dayOf(points[i].set.at)}'],
        others: [
          if (repMaxes) ...[estimateNumber(points[i].three), estimateNumber(points[i].five)],
        ],
      ),
    );
  }
}
