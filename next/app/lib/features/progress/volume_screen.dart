/// How much is done in a week. Strength: hard sets and tonnage, by the week of the calendar or
/// of the program, for everything or for one kind of lift; the exercises of the chosen week
/// stand below and open their sets. Cardio, and both together, are in volume_cardio.dart.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'lift_screen.dart';
import 'progress_widgets.dart';
import 'reads.dart';
import 'volume_cardio.dart';
import 'work_sets_sheet.dart';

const _groups = <LiftGroup?>[
  null,
  LiftGroupSquat(),
  LiftGroupBench(),
  LiftGroupDeadlift(),
  LiftGroupOther(),
];

Work _workOf(VolumeWeek week, LiftGroup? group) => switch (group) {
  LiftGroupSquat() => week.squat,
  LiftGroupBench() => week.bench,
  LiftGroupDeadlift() => week.deadlift,
  LiftGroupOther() => week.other,
  _ => week.all,
};

enum _Kind { all, strength, cardio }

class VolumeScreen extends StatefulWidget {
  const VolumeScreen({super.key});

  @override
  State<VolumeScreen> createState() => _VolumeScreenState();
}

class _VolumeScreenState extends State<VolumeScreen> {
  _Kind _kind = _Kind.strength;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return PageScaffold(
      key: const Key('volume-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: w.training, title: w.volume, bottom: Space.x4),
        FittinSegmented<_Kind>(
          value: _kind,
          options: [
            (_Kind.all, w.allKinds),
            (_Kind.strength, w.strengthKind),
            (_Kind.cardio, w.cardio),
          ],
          onChanged: (kind) => setState(() => _kind = kind),
        ),
        const SizedBox(height: Space.x4),
        switch (_kind) {
          _Kind.all => const AllVolume(),
          _Kind.strength => const _StrengthVolume(),
          _Kind.cardio => const CardioVolume(),
        },
      ],
    );
  }
}

class _StrengthVolume extends StatefulWidget {
  const _StrengthVolume();

  @override
  State<_StrengthVolume> createState() => _StrengthVolumeState();
}

class _StrengthVolumeState extends State<_StrengthVolume>
    with Reads<List<VolumeWeek>, _StrengthVolume> {
  VolumeBy _by = const VolumeByWeek();
  LiftGroup? _group;
  bool _tonnage = false;

  /// The chosen week; the current one until the lifter chooses.
  int? _week;

  @override
  Future<List<VolumeWeek>> ask(Core core) => core.volume(_by);

  /// The weeks that are shown stay until those of the other kind are here.
  Future<void> _count(VolumeBy by) async {
    final (before, had) = (_by, answer);
    setState(() {
      _by = by;
      _week = null;
    });
    await read();
    if (mounted && identical(answer, had)) setState(() => _by = before);
  }

  /// What the weeks are: next to the bars, or under the words that there are none.
  Widget _kinds() => FittinSegmented<VolumeBy>(
    value: _by,
    options: [
      (const VolumeByWeek(), context.w.byWeek),
      (const VolumeByPlanWeek(), context.w.byPlan),
    ],
    onChanged: _count,
  );

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final weeks = answer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (weeks == null)
          PageState(
            failed: failed,
            onRetry: read,
            skeleton: const [
              Skeleton(height: 300, radius: Radii.card),
              Skeleton(height: 260, radius: Radii.card),
            ],
          )
        else if (weeks.isEmpty) ...[
          EmptyState(
            icon: Icons.bar_chart_rounded,
            title: w.volumeEmptyTitle,
            body: _by is VolumeByPlanWeek ? w.planEmpty : w.volumeEmptyBody,
          ),
          if (_by is VolumeByPlanWeek) ...[const SizedBox(height: Space.x4), _kinds()],
        ] else
          ..._page(weeks),
      ],
    );
  }

  String _name(VolumeWeek week) {
    final w = context.w;
    if (week.plan case final plan?) {
      final kind = w.kind(plan.kind);
      return kind.isEmpty ? w.planWeek(plan.number) : '${w.planWeek(plan.number)} · $kind';
    }
    return week.current ? w.thisWeek : w.span(week.first, week.last);
  }

  List<Widget> _page(List<VolumeWeek> weeks) {
    final w = context.w;
    final t = context.tokens;
    final current = weeks.indexWhere((week) => week.current);
    final chosen = (_week ?? (current < 0 ? weeks.length - 1 : current)).clamp(0, weeks.length - 1);
    final week = weeks[chosen];
    final work = _workOf(week, _group);
    final exercises = [
      for (final one in week.exercises)
        if (_group == null || one.group == _group) one,
    ];
    final lb = !isKg(week.all.volume.unit);
    final volume = volumeText(work.volume).split(' ');
    return [
      Wrap(
        spacing: Space.x2,
        children: [
          for (final group in _groups)
            FittinChip(
              key: Key('group-${group.runtimeType}'),
              label: w.group(group),
              selected: _group == group,
              onTap: () => setState(() => _group = group),
            ),
        ],
      ),
      const SizedBox(height: Space.x2),
      FittinCard(
        padding: const EdgeInsets.fromLTRB(Space.x2, Space.x4, Space.x2, Space.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      _name(week),
                      key: const Key('chosen-week'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.heading,
                    ),
                  ),
                  if (week.plan != null || week.current)
                    Text(
                      w.span(week.first, week.last),
                      style: context.type.label.copyWith(
                        color: t.fgMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.x2),
            Row(
              children: [
                Expanded(
                  child: _Measure(
                    key: const Key('hard-sets'),
                    label: w.hardSetsWord,
                    value: '${work.hardSets}',
                    selected: !_tonnage,
                    onTap: () => setState(() => _tonnage = false),
                  ),
                ),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: _Measure(
                    key: const Key('tonnage'),
                    label: w.tonnage,
                    value: volume.first,
                    unit: volume.last,
                    selected: _tonnage,
                    onTap: () => setState(() => _tonnage = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.x3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x2),
              child: BarChart(
                chosen: chosen,
                onChosen: (week) => setState(() => _week = week),
                unit: _tonnage ? (lb ? 'k lb' : 't') : null,
                bars: [
                  for (final week in weeks)
                    ChartBar(
                      value: _tonnage
                          ? _workOf(week, _group).volume.value / 1000
                          : _workOf(week, _group).hardSets.toDouble(),
                      label: week.plan == null
                          ? w.dayMonth(week.first)
                          : w.planWeekShort(week.plan!.number),
                      semanticsLabel:
                          '${_name(week)}: ${w.hardSets(_workOf(week, _group).hardSets)}, '
                          '${volumeText(_workOf(week, _group).volume)}',
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.x2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x2),
              child: _kinds(),
            ),
          ],
        ),
      ),
      SectionLabel(
        w.madeOf,
        trailing: week.workouts.isEmpty ? null : w.workouts(week.workouts.length),
      ),
      if (exercises.isEmpty)
        Text(
          week.workouts.isEmpty ? w.nothingThisWeek : w.nothingOfGroup,
          style: context.type.label.copyWith(color: t.fgMuted),
        )
      else
        RowsCard(
          inset: Space.x4,
          children: [
            for (final one in exercises)
              ListRow(
                key: Key('work-${one.exercise.id}'),
                title: one.exercise.name,
                sub: [
                  if (one.work.volume.value > 0) volumeText(one.work.volume),
                  w.workouts(one.workouts),
                ].join(' · '),
                trailing: BigNum(
                  '${one.work.hardSets}',
                  unit: w.setsWord(one.work.hardSets),
                  size: NumSize.inline,
                ),
                chevron: true,
                onTap: () => showWorkSets(
                  context,
                  exercise: one.exercise,
                  workouts: week.workouts,
                  eyebrow: _name(week),
                  onLift: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => LiftScreen(exercise: one.exercise)),
                  ),
                ),
              ),
          ],
        ),
      HelpText(w.volumeHelp),
    ];
  }
}

/// A number of the chosen week that also chooses what the bars show.
class _Measure extends StatelessWidget {
  const _Measure({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    required this.selected,
    required this.onTap,
  });

  final String label, value;
  final String? unit;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      onTap: onTap,
      selected: selected,
      pressedScale: 1,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.small),
        padding: const EdgeInsets.fromLTRB(Space.x2, 10, Space.x2, 10),
        decoration: BoxDecoration(
          color: selected ? t.accentDim : t.accentDim.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(Radii.inner),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Eyebrow(label, color: selected ? t.accent : null),
            ),
            const SizedBox(height: 6),
            BigNum(value, unit: unit),
          ],
        ),
      ),
    );
  }
}
