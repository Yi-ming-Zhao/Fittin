/// One lift (DESIGN.md §4.6): what the lifter can do now and why, its curve, the heaviest
/// weight for each number of reps, and every workout with it.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'estimate_sheet.dart';
import 'formula_sheet.dart';
import 'lift_chart.dart';
import 'progress_widgets.dart';
import 'reads.dart';
import 'work_sets_sheet.dart';

/// Workouts on the page before "Show all".
const _first = 8;

enum _Range { months3, year, all }

class LiftScreen extends StatefulWidget {
  const LiftScreen({super.key, required this.exercise});

  final ExerciseName exercise;

  @override
  State<LiftScreen> createState() => _LiftScreenState();
}

class _LiftScreenState extends State<LiftScreen> with Reads<ExerciseProgress, LiftScreen> {
  _Range? _range;
  bool _allDays = false;

  @override
  Future<ExerciseProgress> ask(Core core) => core.exerciseProgress(widget.exercise.id);

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final page = answer;
    return PageScaffold(
      key: const Key('lift-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: w.liftEyebrow,
          title: page?.lift.exercise.name ?? widget.exercise.name,
          bottom: Space.x4,
        ),
        if (page == null)
          PageState(failed: failed, onRetry: read, skeleton: const [_Loading()])
        else
          ..._page(page),
      ],
    );
  }

  List<Widget> _page(ExerciseProgress page) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final lift = page.lift;
    final points = _inRange(lift.points);
    final days = _allDays ? page.history : page.history.take(_first).toList();
    return [
      _Now(lift: lift),
      const SizedBox(height: Space.x5),
      _Bests(page: page),
      if (lift.stall != null) ...[const SizedBox(height: Space.cardGap), StallNote(lift: lift)],
      SectionLabel(w.strength),
      FittinCard(
        padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x4, Space.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LiftChart(
              lift: lift,
              points: points,
              repMaxes: true,
              marks: {
                for (final day in page.history)
                  if (day.milestone) day.workout,
              },
              height: 230,
            ),
            if (_ranges(lift.points) case final ranges when ranges.length > 1) ...[
              const SizedBox(height: Space.x2),
              FittinSegmented<_Range>(
                value: _shown(lift.points),
                options: [
                  for (final range in ranges)
                    (
                      range,
                      switch (range) {
                        _Range.months3 => w.range3m,
                        _Range.year => w.range1y,
                        _Range.all => w.rangeAll,
                      },
                    ),
                ],
                onChanged: (range) => setState(() => _range = range),
              ),
            ],
          ],
        ),
      ),
      if (points.isNotEmpty) HelpText(w.linesHelp),
      if (page.records.isNotEmpty) ...[
        SectionLabel(w.repRecords),
        _RepTable(page: page),
        HelpText(w.coveredHelp),
      ],
      SectionLabel(w.history, trailing: '${page.history.length}'),
      RowsCard(
        inset: Space.x4 + DayBlock.widthOf(context) + Space.x3,
        children: [
          for (final day in days)
            ExerciseDayRow(day: day, onTap: () => openWorkout(context, day.workout)),
        ],
      ),
      if (days.length < page.history.length)
        Center(
          child: TextAction(
            key: const Key('all-days'),
            label: w.showMore(page.history.length),
            onPressed: () => setState(() => _allDays = true),
          ),
        ),
      SectionLabel(w.formula),
      RowGroup(
        children: [
          SettingsRow(
            key: const Key('lift-formula'),
            icon: Icons.functions_rounded,
            label: w.formulaTitle,
            sub: w.formulaName(context.app.settings?.formula ?? const FormulaEpley()),
            onTap: () => showFormulas(context, exercise: lift.exercise.id),
          ),
        ],
      ),
      const SizedBox(height: Space.x4),
      Text(' ', style: type.label.copyWith(color: t.fgMuted)),
    ];
  }

  // ---- The time the curve shows ----

  static DateTime _from(_Range range) {
    final now = DateTime.now();
    return switch (range) {
      _Range.months3 => DateTime(now.year, now.month - 3, now.day),
      _Range.year => DateTime(now.year - 1, now.month, now.day),
      _Range.all => DateTime(0),
    };
  }

  static List<StrengthPoint> _since(List<StrengthPoint> points, _Range range) {
    final from = _from(range);
    return [
      for (final point in points)
        if (!at(point.set.at).isBefore(from)) point,
    ];
  }

  /// Only ranges that show something else than the next longer one.
  static List<_Range> _ranges(List<StrengthPoint> points) {
    final ranges = <_Range>[];
    for (final range in _Range.values) {
      final here = _since(points, range).length;
      final shorter = ranges.isEmpty ? 1 : _since(points, ranges.last).length;
      if (here > shorter) ranges.add(range);
    }
    return ranges;
  }

  _Range _shown(List<StrengthPoint> points) {
    final ranges = _ranges(points);
    final wanted = _range;
    if (wanted != null && ranges.contains(wanted)) return wanted;
    return ranges.contains(_Range.year) ? _Range.year : _Range.all;
  }

  List<StrengthPoint> _inRange(List<StrengthPoint> points) =>
      _ranges(points).length > 1 ? _since(points, _shown(points)) : points;
}

/// The number of the page: the estimate, how it changed, and the way to its reason.
class _Now extends StatelessWidget {
  const _Now({required this.lift});

  final LiftProgress lift;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final estimate = lift.estimate;
    if (estimate == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(w.e1rmNow),
          const SizedBox(height: Space.x1),
          BigNum('—', size: NumSize.hero, color: t.fgFaint),
          Text(w.nothingToEstimate, style: type.label.copyWith(color: t.fgMuted)),
        ],
      );
    }
    final best = estimate.best;
    final change = estimate.change30d;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(w.e1rmNow),
        const SizedBox(height: Space.x1),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: Space.x4,
          children: [
            BigNum(
              estimateNumber(best.e1rm),
              unit: unitText(best.e1rm.unit),
              size: NumSize.hero,
              color: estimate.recent ? null : t.fgDim,
            ),
            if (change != null)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: ChangeIn30(change)),
          ],
        ),
        Pressable(
          key: const Key('why-estimate'),
          onTap: () => showEstimate(context, lift),
          pressedScale: 1,
          borderRadius: BorderRadius.circular(Radii.inner),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Targets.min),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    '${w.from(w.done(best.set.done), w.dayOf(best.set.at))}, '
                    '${estimate.recent ? w.bestOf30 : w.bestUpTo(w.dayOf(lift.points.last.set.at))}',
                    style: type.label.copyWith(fontFeatures: tabular),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.info_outline_rounded, size: 16, color: t.fgMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Best single, best set, workouts: three numbers in one card.
class _Bests extends StatelessWidget {
  const _Bests({required this.page});

  final ExerciseProgress page;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final lift = page.lift;
    final single = lift.single, best = page.best?.set ?? lift.heaviest;
    Widget stat(String label, Widget value, String below, VoidCallback? onTap) => Expanded(
      child: Pressable(
        onTap: onTap,
        pressedScale: 1,
        borderRadius: BorderRadius.circular(Radii.inner),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(fit: BoxFit.scaleDown, child: Eyebrow(label)),
              const SizedBox(height: Space.x2),
              SizedBox(
                height: 28 * MediaQuery.textScalerOf(context).scale(1),
                child: Align(alignment: Alignment.centerLeft, child: value),
              ),
              const SizedBox(height: 2),
              Text(
                below,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.label.copyWith(
                  fontSize: 12,
                  height: 16 / 12,
                  color: t.fgMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final numbers = type.numberAt(22);
    Widget value(String text, [String? unit]) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text,
              style: text == '—' ? numbers.copyWith(color: t.fgFaint) : numbers,
            ),
            if (unit != null) TextSpan(text: ' $unit', style: type.unitFor(numbers)),
          ],
        ),
        maxLines: 1,
      ),
    );
    final line = Container(
      width: hairline(context),
      margin: const EdgeInsets.symmetric(vertical: Space.x4),
      color: t.divider,
    );
    return FittinCard(
      highlight: true,
      padding: const EdgeInsets.symmetric(horizontal: Space.x1),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            stat(
              w.bestSingle,
              single?.done.weight == null
                  ? value('—')
                  : value(number(single!.done.weight!.value), unitText(single.done.weight!.unit)),
              single == null ? w.noSingle : w.dayOf(single.at),
              single == null ? null : () => openWorkout(context, single.workout),
            ),
            line,
            stat(
              w.bestSet,
              value(
                best == null
                    ? '—'
                    : w.done(DoneSet(weight: best.done.weight, reps: best.done.reps)),
              ),
              best == null ? '' : w.dayOf(best.at),
              best == null ? null : () => openWorkout(context, best.workout),
            ),
            line,
            stat(
              w.times,
              value('${lift.sessions}'),
              lift.lastAt == null ? '' : w.sinceDay(w.dayOf(lift.lastAt!)),
              null,
            ),
          ],
        ),
      ),
    );
  }
}

/// The heaviest weight for 1 to 10 reps, when it was, and what would go now.
class _RepTable extends StatelessWidget {
  const _RepTable({required this.page});

  final ExerciseProgress page;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final head = type.eyebrow.copyWith(letterSpacing: type.zh ? 0 : 0.4);
    final num = type.numInline.copyWith(fontSize: 16);
    final records = {for (final record in page.records) record.reps: record};
    final now = {for (final max in page.repMaxes) max.reps: max.weight};
    Widget cells(Widget reps, Widget best, Widget day, Widget now) => Row(
      children: [
        SizedBox(width: 44 * MediaQuery.textScalerOf(context).scale(1), child: reps),
        Expanded(flex: 10, child: best),
        Expanded(flex: 8, child: day),
        Expanded(
          flex: 9,
          child: Align(alignment: Alignment.centerRight, child: now),
        ),
      ],
    );
    return RowsCard(
      inset: Space.x4,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.x4, 14, Space.x4, 10),
          child: cells(
            Text(w.colReps, style: head),
            Text(w.colBest, style: head),
            const SizedBox.shrink(),
            Text(w.colNow, style: head, textAlign: TextAlign.right),
          ),
        ),
        for (var reps = 1; reps <= 10; reps++)
          _row(context, cells, reps, records[reps], now[reps], num, t),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    Widget Function(Widget, Widget, Widget, Widget) cells,
    int reps,
    RepRecord? record,
    Weight? now,
    TextStyle num,
    FittinTheme t,
  ) {
    final w = context.w;
    final type = context.type;
    final weight = record?.set.done.weight;
    final ink = record == null
        ? t.fgFaint
        : record.covered
        ? t.fgMuted
        : t.fg;
    Widget weightCell(String text, WeightUnit? unit, Color ink) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text,
              style: num.copyWith(color: ink),
            ),
            if (unit != null) TextSpan(text: ' ${unitText(unit)}', style: type.unitFor(num)),
          ],
        ),
        maxLines: 1,
      ),
    );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Targets.min),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.x4),
        child: cells(
          Text('$reps', style: num.copyWith(color: t.fgMuted)),
          Align(
            alignment: Alignment.centerLeft,
            child: weight == null
                ? weightCell('—', null, ink)
                : weightCell(number(weight.value), weight.unit, ink),
          ),
          Text(
            record == null ? '' : w.dayOf(record.set.at),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
          ),
          now == null
              ? weightCell('—', null, t.fgFaint)
              : weightCell('≈ ${estimateNumber(now)}', null, t.fgDim),
        ),
      ),
    );
    if (record == null) return row;
    return Pressable(
      key: Key('rep-$reps'),
      onTap: () => openWorkout(context, record.set.workout),
      pressedScale: 1,
      child: row,
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Skeleton(width: 110, height: 11),
      SizedBox(height: Space.x3),
      Skeleton(width: 190, height: 52),
      SizedBox(height: Space.x4),
      Skeleton(width: 240, height: 14),
      SizedBox(height: Space.x6),
      Skeleton(height: 100, radius: Radii.card),
      SizedBox(height: Space.section),
      Skeleton(height: 290, radius: Radii.card),
      SizedBox(height: Space.section),
      Skeleton(height: 240, radius: Radii.card),
    ],
  );
}
