/// A planned day in short: per exercise, its sets grouped ("3 × 5 · 100 kg @8") with
/// every weight a link to why, and what was done last time.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/state.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import 'common.dart';
import '../features/session/why_sheet.dart';

class PlanView extends StatelessWidget {
  const PlanView({super.key, required this.day});

  final PlannedDay day;

  @override
  Widget build(BuildContext context) {
    final p = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < day.slots.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              border: i == 0 ? null : Border(top: BorderSide(color: p.borderSubtle)),
            ),
            child: SlotSummary(slot: day.slots[i]),
          ),
      ],
    );
  }
}

/// Sets next to each other with the same plan.
class _Run {
  _Run(this.first);

  final PlannedSet first;
  int count = 1;

  bool takes(PlannedSet set) =>
      set.role == first.role &&
      set.reps == first.reps &&
      set.rpe == first.rpe &&
      set.optional == first.optional &&
      _sameTarget(set.target, first.target);

  static bool _sameTarget(Target a, Target b) {
    if (a is TargetLoad && b is TargetLoad) return sameWeight(a.value.weight, b.value.weight);
    return a.runtimeType == b.runtimeType && a == b;
  }
}

class SlotSummary extends StatelessWidget {
  const SlotSummary({super.key, required this.slot});

  final PlannedSlot slot;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final warmups = slot.sets.where((set) => set.role is RoleWarmup).length;
    final runs = <_Run>[];
    for (final set in slot.sets.where((set) => set.role is RoleWork)) {
      if (runs.isNotEmpty && runs.last.takes(set)) {
        runs.last.count++;
      } else {
        runs.add(_Run(set));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          slot.exercise.name,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        ),
        if (warmups > 0) Muted(s.n('warmups', warmups), size: 14),
        for (final run in runs) _RunLine(run: run, exercise: slot.exercise.name),
        if (slot.lastTime.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Muted(
              '${s.t(slot.lastTimeOtherDay ? 'lastTimeOther' : 'lastTime')}: '
              '${lastTimeText(s, slot.lastTime)}',
              size: 13,
            ),
          ),
      ],
    );
  }
}

class _RunLine extends StatelessWidget {
  const _RunLine({required this.run, required this.exercise});

  final _Run run;
  final String exercise;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.tokens;
    final set = run.first;
    final reps = set.reps;
    final rpe = set.rpe == null ? '' : ' @${number(set.rpe!)}';
    final head = '${run.count} × ${repsText(s, reps)}';
    final target = set.target;
    final style = TextStyle(fontSize: 14.5, color: p.fg, fontFeatures: tabular);
    final Widget weight = switch (target) {
      TargetLoad(:final value) => InkWell(
        key: const Key('why-link'),
        onTap: () => showWhy(context, exercise: exercise, setLabel: head, planned: set),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Text(
            weightText(value.weight),
            style: style.copyWith(
              color: p.accent,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
              decorationColor: p.accent,
              decorationThickness: 1.5,
            ),
          ),
        ),
      ),
      TargetMissing(what: MissingMax()) => Text(
        s.t('weightFromMax'),
        style: style.copyWith(color: p.fgDim),
      ),
      TargetMissing(what: MissingWorkingWeight()) => Text(
        s.t('yourChoice'),
        style: style.copyWith(color: p.fgDim),
      ),
      TargetMissing(what: MissingTopSet()) => Text(
        s.t('weightFromTop'),
        style: style.copyWith(color: p.fgDim),
      ),
      _ => Text(s.t('yourChoice'), style: style.copyWith(color: p.fgDim)),
    };
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$head · ', style: style),
        weight,
        if (rpe.isNotEmpty) Text(rpe, style: style),
        if (reps is RepsAmrap)
          Text(
            '  ${s.t('amrapShort', {'min': reps.min})}',
            style: style.copyWith(color: p.fgDim, fontSize: 13),
          ),
        if (set.optional)
          Text('  (${s.t('optional')})', style: style.copyWith(color: p.fgDim, fontSize: 13)),
      ],
    );
  }
}
