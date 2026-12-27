/// One day of a plan, set by set: reps, where the weight comes from, the kind of set, the
/// rest and the plan's note (1.6 `plan_day_detail_screen.dart`). Read only.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'plan_files.dart';
import 'plan_table_strings.dart';
import 'plan_words.dart';
import 'plans_strings.dart';
import 'plans_widgets.dart';

class PlanDayScreen extends StatelessWidget {
  const PlanDayScreen({super.key, required this.program, required this.span, required this.day});

  final ProgramView program;
  final WeekSpan span;

  /// From 0.
  final int day;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final view = span.week.days[day];
    final eyebrow = span.first == span.last
        ? s.ps('dayOf', {'i': span.first, 'n': day + 1})
        : s.ps('dayOfSpan', {'i': span.first, 'j': span.last, 'n': day + 1});
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: eyebrow,
          title: view.name,
          subtitle:
              '${s.pn('exCount', view.slots.length)} · ${s.ps('minutes', {'n': view.minutes})}',
          trailing: [
            GlassIconButton(
              key: const Key('day-calendar'),
              icon: Icons.edit_calendar_rounded,
              tooltip: PlanTableWords(s).toCalendar,
              onPressed: () => giveDay(
                context,
                program: program.program.id,
                at: placeOf(program, span, day),
                name: view.name,
              ),
            ),
          ],
        ),
        for (final (i, slot) in view.slots.indexed) ...[
          if (i > 0) const SizedBox(height: Space.cardGap),
          _SlotCard(program: program, slot: slot),
        ],
      ],
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.program, required this.slot});

  final ProgramView program;
  final SlotView slot;

  /// The kinds of the work sets: a heavier first set is the top set, lighter ones after
  /// it are back-offs, when the shares of the same max say so.
  String _kind(BuildContext context, int at) {
    final s = context.s;
    final group = slot.groups[at];
    if (group.role is RoleWarmup) return s.ps('warm');
    if (group.load is PlanLoadOfTopSet || group.rated != null) return s.ps('backoff');
    final work = [...slot.groups.where((one) => one.role is RoleWork)];
    final first = work.first.load, load = group.load;
    if (first is PlanLoadOfMax && work.length > 1) {
      final shares = [
        for (final one in work)
          if (one.load case PlanLoadOfMax(:final share)) share,
      ];
      final lighter = shares.any((share) => share < first.share - 0.0005);
      if (lighter && identical(group, work.first)) return s.ps('topSet');
      if (load is PlanLoadOfMax && load.share < first.share - 0.0005) return s.ps('backoff');
    }
    return s.ps('work');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final rest = slot.restSeconds;
    final facts = [
      if (rest != null) s.ps('rest', {'t': clock(rest)}),
      if (slot.superset != null) s.ps('superset', {'label': slot.superset}),
    ];
    var count = 0;
    final rows = <Widget>[];
    for (final (at, group) in slot.groups.indexed) {
      final kind = _kind(context, at);
      final warm = group.role is RoleWarmup;
      final rpe = group.rpe == null
          ? null
          : s.ps(group.untilRpe ? 'untilRpe' : 'rpe', {'rpe': number(group.rpe!)});
      for (var i = 0; i < group.sets; i++) {
        count++;
        rows.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.x2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SizedBox(
                  width: 28,
                  child: Text('$count', style: type.numInline.copyWith(color: t.fgMuted)),
                ),
                SizedBox(
                  width: 52,
                  child: BigNum(
                    '× ${planReps(s, group.reps)}',
                    size: NumSize.inline,
                    color: warm ? t.fgDim : null,
                  ),
                ),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Text(
                    [
                      loadText(s, program, slot, group),
                      ?rpe,
                      ?dropsText(s, group.drops),
                    ].join(' · '),
                    style: type.label.copyWith(color: warm ? t.fgMuted : t.fgDim),
                  ),
                ),
                const SizedBox(width: Space.x2),
                Text(kind, style: type.label.copyWith(color: warm ? t.fgFaint : t.fgMuted)),
              ],
            ),
          ),
        );
      }
    }
    return FittinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(slot.exercise.name, style: type.heading),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(facts.join(' · '), style: type.label.copyWith(color: t.fgMuted)),
          ],
          const SizedBox(height: Space.x3),
          const PlanDivider(),
          const SizedBox(height: Space.x1),
          ...rows,
          if (slot.note.isNotEmpty) ...[
            const SizedBox(height: Space.x2),
            Text(slot.note, style: type.label.copyWith(color: t.fgDim)),
          ],
        ],
      ),
    );
  }
}
