/// The volume of cardio: the time of each week, its totals and its records; and a week of
/// strength and cardio together, day by day.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/cardio_rows.dart';
import '../../widgets/month_grid.dart';
import '../../widgets/workout_row.dart';
import '../cardio/cardio_screen.dart';
import 'progress_widgets.dart';
import 'reads.dart';

const _skeleton = [
  Skeleton(height: 300, radius: Radii.card),
  WorkoutGroup(children: [WorkoutRowSkeleton(), WorkoutRowSkeleton()]),
];

class CardioVolume extends StatefulWidget {
  const CardioVolume({super.key});

  @override
  State<CardioVolume> createState() => _CardioVolumeState();
}

class _CardioVolumeState extends State<CardioVolume>
    with Reads<List<CardioWeekView>, CardioVolume> {
  /// The chosen week; the last one with cardio until the lifter chooses.
  int? _week;

  @override
  Future<List<CardioWeekView>> ask(Core core) => core.cardioWeeks();

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final weeks = answer;
    if (weeks == null) return PageState(failed: failed, onRetry: read, skeleton: _skeleton);
    if (weeks.isEmpty) {
      return EmptyState(
        icon: Icons.directions_run_rounded,
        title: w.cardioEmptyTitle,
        body: w.cardioEmptyBody,
      );
    }
    String name(CardioWeekView week) => week.current ? w.thisWeek : w.span(week.first, week.last);
    final open = weekToOpen(weeks, (week) => week.cards.isNotEmpty);
    final chosen = (_week ?? open).clamp(0, weeks.length - 1);
    final week = weeks[chosen];
    final total = week.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          key: const Key('cardio-volume'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      name(week),
                      key: const Key('chosen-week'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.heading,
                    ),
                  ),
                  if (week.current)
                    Text(
                      w.span(week.first, week.last),
                      style: context.type.label.copyWith(
                        color: t.fgMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.x4),
              CardioFacts(
                facts: [
                  (w.time, secondsText(total.seconds), null),
                  (
                    w.distance,
                    total.km == null ? '—' : number1(total.km!),
                    total.km == null ? null : 'km',
                  ),
                  (w.activities, '${total.activities}', null),
                ],
              ),
              const SizedBox(height: Space.x4),
              BarChart(
                chosen: chosen,
                onChosen: (week) => setState(() => _week = week),
                unit: 'min',
                color: t.info,
                bars: [
                  for (final week in weeks)
                    ChartBar(
                      value: week.total.seconds / 60,
                      label: w.dayMonth(week.first),
                      semanticsLabel:
                          '${name(week)}: ${longTime(context.s, week.total.seconds)}, '
                          '${w.activitiesOf(week.total.activities)}',
                    ),
                ],
              ),
            ],
          ),
        ),
        SectionLabel(w.madeOf),
        if (week.cards.isEmpty)
          Text(w.noCardioThisWeek, style: context.type.label.copyWith(color: t.fgMuted))
        else
          WorkoutGroup(
            children: [
              for (final card in week.cards)
                CardioRow(
                  key: Key('cardio-${card.id}'),
                  card: card,
                  withMonth: false,
                  onTap: () => openCardio(context, card.id),
                ),
            ],
          ),
      ],
    );
  }
}

typedef _Both = ({List<VolumeWeek> strength, List<CardioWeekView> cardio});

class AllVolume extends StatefulWidget {
  const AllVolume({super.key});

  @override
  State<AllVolume> createState() => _AllVolumeState();
}

class _AllVolumeState extends State<AllVolume> with Reads<_Both, AllVolume> {
  /// How many weeks ago; the last week with anything in it until the lifter chooses.
  int? _chosen;

  @override
  Future<_Both> ask(Core core) async =>
      (strength: await core.volume(const VolumeByWeek()), cardio: await core.cardioWeeks());

  static int _open(_Both both) {
    int ago<T>(List<T> weeks, bool Function(T week) done) => weeks.any(done)
        ? weeks.length - 1 - weekToOpen(weeks, done)
        : math.max(both.strength.length, both.cardio.length);
    final open = math.min(
      ago(both.strength, (week) => week.workouts.isNotEmpty),
      ago(both.cardio, (week) => week.cards.isNotEmpty),
    );
    return open < math.max(both.strength.length, both.cardio.length) ? open : 0;
  }

  /// Both lists end with this week; one may begin earlier than the other.
  static T? _weekAgo<T>(List<T> weeks, int ago) =>
      ago < weeks.length ? weeks[weeks.length - 1 - ago] : null;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final both = answer;
    if (both == null) return PageState(failed: failed, onRetry: read, skeleton: _skeleton);
    if (both.strength.isEmpty && both.cardio.isEmpty) {
      return EmptyState(
        icon: Icons.bar_chart_rounded,
        title: w.volumeEmptyTitle,
        body: w.bothEmptyBody,
      );
    }
    final ago = _chosen ?? _open(both);
    final strength = _weekAgo(both.strength, ago);
    final cardio = _weekAgo(both.cardio, ago);
    final earlier = ago + 1 < both.strength.length || ago + 1 < both.cardio.length;
    final (first, last) = strength == null
        ? (cardio!.first, cardio.last)
        : (strength.first, strength.last);
    final span = w.span(first, last);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          padding: const EdgeInsets.fromLTRB(Space.x2, Space.x2, Space.x2, Space.card),
          child: Column(
            children: [
              Row(
                children: [
                  StepArrow(
                    key: const Key('week-before'),
                    icon: Icons.chevron_left_rounded,
                    label: w.earlierWeek,
                    onTap: earlier ? () => setState(() => _chosen = ago + 1) : null,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          ago == 0 ? w.thisWeek : span,
                          key: const Key('chosen-week'),
                          textAlign: TextAlign.center,
                          style: context.type.heading,
                        ),
                        if (ago == 0)
                          Text(
                            span,
                            style: context.type.label.copyWith(
                              color: t.fgMuted,
                              fontWeight: FontWeight.w400,
                              fontFeatures: tabular,
                            ),
                          ),
                      ],
                    ),
                  ),
                  StepArrow(
                    key: const Key('week-after'),
                    icon: Icons.chevron_right_rounded,
                    label: w.laterWeek,
                    onTap: ago > 0 ? () => setState(() => _chosen = ago - 1) : null,
                  ),
                ],
              ),
              const SizedBox(height: Space.x3),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _Total(
                        key: const Key('total-strength'),
                        label: w.strengthKind,
                        color: t.accent,
                        value: strength == null ? '—' : volumeText(strength.all.volume),
                        lines: [
                          w.workouts(strength?.workouts.length ?? 0),
                          w.hardSets(strength?.all.hardSets ?? 0),
                        ],
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: hairline(context), color: t.borderSubtle),
                    Expanded(
                      child: _Total(
                        key: const Key('total-cardio'),
                        label: w.cardio,
                        color: t.info,
                        value: secondsText(cardio?.total.seconds ?? 0),
                        lines: [
                          w.activitiesOf(cardio?.total.activities ?? 0),
                          if (cardio?.total.km case final km?) '${number1(km)} km',
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionLabel(w.dayByDay),
        _Days(first: first, last: last, cardio: cardio?.cards ?? const []),
      ],
    );
  }
}

/// What one kind of training adds up to: its name with its colour, the number that says the
/// most, and the rest under it.
class _Total extends StatelessWidget {
  const _Total({
    super.key,
    required this.label,
    required this.color,
    required this.value,
    required this.lines,
  });

  final String label, value;
  final Color color;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final parts = value.split(' ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(child: Eyebrow(label)),
            ],
          ),
          const SizedBox(height: Space.x2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: BigNum(parts.first, unit: parts.length > 1 ? parts.last : null),
          ),
          const SizedBox(height: Space.x2),
          for (final line in lines)
            Text(
              line,
              style: context.type.label.copyWith(
                color: t.fgMuted,
                fontWeight: FontWeight.w400,
                fontFeatures: tabular,
              ),
            ),
        ],
      ),
    );
  }
}

/// The workouts and the cardio of a week in one list, the newest first.
class _Days extends StatefulWidget {
  const _Days({required this.first, required this.last, required this.cardio});

  final Date first, last;
  final List<CardioCard> cardio;

  @override
  State<_Days> createState() => _DaysState();
}

class _DaysState extends State<_Days> with Reads<List<WorkoutCard>, _Days> {
  @override
  Future<List<WorkoutCard>> ask(Core core) => core.workoutsBetween(widget.first, widget.last);

  @override
  void didUpdateWidget(_Days old) {
    super.didUpdateWidget(old);
    if (old.first != widget.first) {
      answer = null;
      read();
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final workouts = answer;
    if (workouts == null) {
      return PageState(
        failed: failed,
        onRetry: read,
        skeleton: const [
          WorkoutGroup(children: [WorkoutRowSkeleton()]),
        ],
      );
    }
    final rows = <(double, Widget)>[
      for (final card in workouts)
        (
          card.startedAt,
          WorkoutRow(
            key: Key('workout-${card.id}'),
            card: card,
            onTap: () => openWorkout(context, card.id),
          ),
        ),
      for (final card in widget.cardio)
        (
          card.at,
          CardioRow(
            key: Key('cardio-${card.id}'),
            card: card,
            withMonth: false,
            withIcon: true,
            onTap: () => openCardio(context, card.id),
          ),
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    if (rows.isEmpty) {
      return Text(
        w.nothingThisWeek,
        style: context.type.label.copyWith(color: context.tokens.fgMuted),
      );
    }
    return WorkoutGroup(children: [for (final (_, row) in rows) row]);
  }
}
