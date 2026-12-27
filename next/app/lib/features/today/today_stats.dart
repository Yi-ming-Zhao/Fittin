/// The two cards under the hero (1.6): how far the program is, and the estimated one-rep
/// max of the milestone lifts, one at a time.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../progress/calendar_screen.dart';
import '../progress/lift_screen.dart';
import 'today_strings.dart';

/// Where a run is in its whole program: the week counted over all blocks.
class CyclePlace {
  const CyclePlace({required this.week, required this.weeks, required this.share});

  /// From 0.
  final int week, weeks;

  /// 0 to 1: weeks done, and the done days of this week.
  final double share;

  /// [program] is needed only when the run has more than one block; null until then.
  static CyclePlace? of(RunView run, ProgramView? program) {
    var before = 0, all = run.weeks;
    if (run.blocks > 1) {
      if (program == null) return null;
      final weeks = [for (final block in program.blocks) block.weeks.length];
      before = weeks.take(run.block).fold(0, (sum, n) => sum + n);
      all = weeks.fold(0, (sum, n) => sum + n);
    }
    if (all == 0) return null;
    final days = run.days.length;
    final done = days == 0 ? 0.0 : run.days.where((day) => day.done).length / days;
    final week = before + run.week;
    return CyclePlace(
      week: week,
      weeks: all,
      share: run.finished ? 1 : ((week + done) / all).clamp(0, 1),
    );
  }
}

class TodayStats extends StatelessWidget {
  const TodayStats({super.key, this.run, this.cycle, this.placing = false, required this.trends});

  final RunView? run;
  final CyclePlace? cycle;

  /// The cycle is still being read: its card keeps its place.
  final bool placing;
  final List<LiftTrend> trends;

  @override
  Widget build(BuildContext context) {
    final w = TodayStrings(context.s);
    final run = this.run, cycle = this.cycle;
    final cards = [
      if (run != null && cycle != null)
        StatCard(
          key: const Key('stat-cycle'),
          // A program of one week that repeats has no cycle to be far in.
          label: cycle.weeks == 1 ? w.thisWeek : w.cycle,
          value: '${(cycle.share * 100).round()}',
          unit: '%',
          caption: cycle.weeks == 1 || run.round > 0
              ? '${w.round(run.round + 1)}${cycle.weeks == 1 ? '' : ' · ${w.week(cycle.week + 1)}'}'
              : w.weekOf(cycle.week + 1, cycle.weeks),
          footer: ProgressStrip(value: cycle.share),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const CalendarScreen(byPlan: true))),
        )
      else if (placing)
        _CycleSkeleton(label: w.cycle),
      if (trends.isNotEmpty) TrendPager(key: const Key('stat-trend'), trends: trends),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, card) in cards.indexed) ...[
            if (i > 0) const SizedBox(width: Space.cardGap),
            Expanded(child: card),
          ],
        ],
      ),
    );
  }
}

/// The cycle card while the program is read, in the size of the card to come.
class _CycleSkeleton extends StatelessWidget {
  const _CycleSkeleton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => FittinCard(
    padding: const EdgeInsets.all(Space.x4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: Space.x3),
        const Skeleton(width: 64, height: 32),
        const SizedBox(height: Space.x3),
        const Skeleton(width: 96, height: 14),
        const SizedBox(height: Space.x3),
        const Skeleton(height: 3),
      ],
    ),
  );
}

/// The estimated max of one lift. A swipe shows the next, a tap opens the page of the lift.
class TrendPager extends StatefulWidget {
  const TrendPager({super.key, required this.trends});

  final List<LiftTrend> trends;

  @override
  State<TrendPager> createState() => _TrendPagerState();
}

class _TrendPagerState extends State<TrendPager> {
  int _at = 0;

  void _go(int by) => setState(() => _at = (_at + by) % widget.trends.length);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = TodayStrings(s);
    final t = context.tokens;
    final all = widget.trends;
    final index = _at % all.length;
    final trend = all[index];
    final change = trend.change30d == null ? null : roundEstimate(trend.change30d!);
    final pages = all.length > 1;
    return GestureDetector(
      onHorizontalDragEnd: !pages
          ? null
          : (drag) {
              final v = drag.primaryVelocity ?? 0;
              if (v.abs() > 80) _go(v < 0 ? 1 : -1);
            },
      child: StatCard(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => LiftScreen(exercise: trend.exercise))),
        label: '${shortLift(trend.exercise, zh: s.zh)} e1RM',
        value: estimateNumber(trend.e1rm),
        unit: unitText(trend.e1rm.unit),
        delta: change == null
            ? null
            : Delta(
                change.value == 0
                    ? Trend.flat
                    : change.value > 0
                    ? Trend.up
                    : Trend.down,
                weightText(Weight(value: change.value.abs(), unit: change.unit)),
                over: w.days30,
                overShort: w.days30Short,
              ),
        caption: change == null ? w.sessions(trend.sessions) : null,
        footer: !pages
            ? null
            : Row(
                children: [
                  for (var i = 0; i < all.length; i++)
                    AnimatedContainer(
                      duration: Motion.of(context, Motion.small),
                      margin: const EdgeInsets.only(right: 5),
                      width: i == index ? 14 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == index ? t.accent : t.border,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// "Squat" for "Barbell Back Squat", so the eyebrow fits half a phone; other names stay.
String shortLift(ExerciseName exercise, {required bool zh}) => switch (exercise.id) {
  'squat' => zh ? '深蹲' : 'Squat',
  'bench' || 'bench_press' => zh ? '卧推' : 'Bench',
  'deadlift' => zh ? '硬拉' : 'Deadlift',
  'overhead_press' => zh ? '推举' : 'Press',
  _ => exercise.name,
};
