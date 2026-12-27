/// What stands under the sets of an exercise: the rest, where its first weight comes from,
/// what its percentages are of, a note, and the labels few plans need.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../../../widgets/exercise_picker.dart';
import '../plan_words.dart';
import 'choice_card.dart';
import 'editor_frame.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'maxes_page.dart';
import 'plan_draft.dart';
import 'plan_editor.dart';
import 'slot_changes.dart';

class ExerciseRows extends StatelessWidget {
  const ExerciseRows({super.key, required this.editor, required this.at});

  final PlanEditor editor;
  final SlotAt at;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final draft = editor.draft!;
    final slot = draft.slot(at)!;
    final track = draft.track(slot.track);
    final lift = draft.lift(slot.lift);
    final note = slot.note.text.trim();
    final labels = [
      ?slot.tier,
      if (slot.superset case final label?) s.es('turnsTag', {'label': label}),
      if (slot.equipment case final kind?) equipmentText(s, kind),
    ];
    return RowGroup(
      children: [
        SettingsRow(
          key: const Key('slot-rest'),
          icon: Icons.timer_outlined,
          label: s.es('restBetween'),
          value: slot.restSeconds == null ? s.es('auto') : clock(slot.restSeconds!),
          onTap: () => _showRest(context),
        ),
        if (track != null)
          SettingsRow(
            key: const Key('slot-start'),
            icon: Icons.flag_outlined,
            label: s.es('firstWeight'),
            sub: startWords(s, draft, track),
            onTap: () => _showStart(context),
          ),
        if (lift != null)
          SettingsRow(
            key: const Key('slot-max'),
            icon: Icons.percent_rounded,
            label: s.es('percentOf'),
            sub: '${liftName(lift.name.text)} · ${maxWord(s, maxKind(draft, lift))}',
            onTap: () => _showMax(context),
          ),
        SettingsRow(
          key: const Key('slot-note'),
          icon: Icons.notes_rounded,
          label: s.es('note'),
          sub: note.isEmpty ? null : note,
          onTap: () async {
            final text = await showTextSheet(
              context,
              title: s.es('note'),
              eyebrow: slot.name.text,
              text: slot.note.text,
              hint: s.es('noteHint'),
            );
            if (text == null) return;
            editor.change(
              (draft) =>
                  draft.withSlot(at, (slot) => slot.copyWith(note: slot.note.copyWith(text: text))),
            );
          },
        ),
        SettingsRow(
          key: const Key('slot-labels'),
          icon: Icons.sell_outlined,
          label: s.es('labels'),
          sub: labels.isEmpty ? s.es('labelsNone') : labels.join(' · '),
          onTap: () => _showLabels(context),
        ),
      ],
    );
  }

  void _slot(SlotForm Function(SlotForm) change) =>
      editor.change((draft) => draft.withSlot(at, change));

  /// A sheet about this exercise that follows the draft.
  Future<void> _sheet(
    BuildContext context,
    String title,
    List<Widget> Function(BuildContext context, PlanDraft draft, SlotForm slot) children,
  ) => showFittinSheet<void>(
    context,
    title: title,
    eyebrow: editor.draft!.slot(at)!.name.text,
    builder: (_) => ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final draft = editor.draft!;
        final slot = draft.slot(at);
        if (slot == null) return const SizedBox.shrink();
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children(context, draft, slot),
          ),
        );
      },
    ),
  );

  Future<void> _showRest(BuildContext context) {
    final s = editor.s;
    void set(int? seconds) => _slot((slot) => slot.copyWith(restSeconds: () => seconds));
    return _sheet(context, s.es('restBetween'), (context, draft, slot) {
      final rest = slot.restSeconds;
      return [
        Wrap(
          spacing: Space.x2,
          children: [
            FittinChip(label: s.es('auto'), selected: rest == null, onTap: () => set(null)),
            for (final seconds in const [60, 90, 120, 180, 240, 300])
              FittinChip(
                key: Key('rest-$seconds'),
                label: clock(seconds),
                number: true,
                selected: rest == seconds,
                onTap: () => set(seconds),
              ),
          ],
        ),
        const SizedBox(height: Space.x2),
        if (rest == null)
          Text(
            s.es('restAutoHelp'),
            style: context.type.label.copyWith(color: context.tokens.fgMuted),
          )
        else
          _ClockRow(label: s.es('exactly'), seconds: rest, onChanged: set),
        const SizedBox(height: Space.x2),
      ];
    });
  }

  Future<void> _showStart(BuildContext context) {
    final s = editor.s;
    return _sheet(context, s.es('firstWeight'), (context, draft, slot) {
      final track = draft.track(slot.track);
      if (track == null) return const [];
      void set(StartForm start) =>
          editor.change((draft) => draft.withTrack(track.copyWith(start: start)));
      final start = track.start;
      final lifts = draft.base.lifts;
      final own = draft.lift(slot.lift) ?? draft.lift(slot.exercise) ?? lifts.firstOrNull;
      return [
        ChoiceCard(
          key: const Key('start-ask'),
          title: s.es('startAsk'),
          sub: s.es('startAskSub'),
          selected: start is StartFormAsk,
          onTap: () => set(const StartFormAsk()),
        ),
        ChoiceCard(
          key: const Key('start-max'),
          title: s.es('startOfMax'),
          sub: s.es('startOfMaxSub'),
          selected: start is StartFormOfMax,
          onTap: () {
            if (start is StartFormOfMax) return;
            if (own != null) return set(StartFormOfMax(lift: own.id, percent: 70));
            editor.change(
              (draft) => withOwnLift(
                draft,
                at,
              ).withTrack(track.copyWith(start: StartFormOfMax(lift: slot.exercise, percent: 70))),
            );
          },
          children: [
            if (start case StartFormOfMax(:final lift, :final percent)) ...[
              if (lifts.length > 1)
                Wrap(
                  spacing: Space.x2,
                  children: [
                    for (final one in lifts)
                      FittinChip(
                        label: '${liftName(one.name.text)} ${maxWord(s, maxKind(draft, one))}',
                        selected: one.id == lift,
                        onTap: () => set(StartFormOfMax(lift: one.id, percent: percent)),
                      ),
                  ],
                ),
              NumberRow(
                label: startWords(s, draft, track),
                value: percent,
                unit: '%',
                step: 2.5,
                least: 2.5,
                most: 150,
                onChanged: (percent) => set(StartFormOfMax(lift: lift, percent: percent)),
              ),
            ],
          ],
        ),
        ChoiceCard(
          key: const Key('start-weight'),
          title: s.es('startWeight'),
          sub: s.es('startWeightSub'),
          selected: start is StartFormWeight,
          onTap: () {
            if (start is StartFormWeight) return;
            final unit = editor.app.unit;
            set(
              StartFormWeight(
                weight: Weight(value: isKg(unit) ? 20 : 45, unit: unit),
              ),
            );
          },
          children: [
            if (start case StartFormWeight(:final weight))
              NumberRow.weight(
                label: s.es('weight'),
                weight: weight,
                onChanged: (weight) => set(StartFormWeight(weight: weight)),
              ),
          ],
        ),
        if (start case StartFormOfTrack(:final track, :final percent))
          ChoiceCard(
            title: s.es('startOfTrack', {'name': trackName(draft, track)}),
            sub: '',
            selected: true,
            onTap: () {},
            children: [
              NumberRow(
                label: startWords(s, draft, draft.track(slot.track)!),
                value: percent,
                unit: '%',
                step: 2.5,
                least: 2.5,
                most: 150,
                onChanged: (percent) => set(StartFormOfTrack(track: track, percent: percent)),
              ),
            ],
          ),
      ];
    });
  }

  Future<void> _showMax(BuildContext context) {
    final s = editor.s;
    return _sheet(context, s.es('percentOf'), (context, draft, slot) {
      final lifts = draft.base.lifts;
      return [
        for (final lift in lifts)
          ChoiceCard(
            key: Key('max-${lift.id}'),
            title: liftName(lift.name.text),
            sub: liftWords(s, draft, lift),
            selected: slot.lift == lift.id,
            onTap: () => _slot((slot) => slot.copyWith(lift: () => lift.id)),
          ),
        if (draft.lift(slot.exercise) == null)
          ChoiceCard(
            key: const Key('max-own'),
            title: slot.name.text,
            sub: s.es('ownMaxSub'),
            selected: false,
            onTap: () => editor.change((draft) => withOwnLift(draft, at)),
          ),
        SettingsRow(
          key: const Key('max-all'),
          icon: Icons.fitness_center_rounded,
          label: s.es('allMaxes'),
          onTap: () {
            final navigator = Navigator.of(context)..pop();
            navigator.push(MaterialPageRoute<void>(builder: (_) => MaxesPage(editor: editor)));
          },
        ),
      ];
    });
  }

  Future<void> _showLabels(BuildContext context) {
    final s = editor.s;
    return _sheet(context, s.es('labels'), (context, draft, slot) {
      final tier = slot.tier;
      Widget chips(List<(String key, String label, bool selected, VoidCallback onTap)> chips) =>
          Wrap(
            spacing: Space.x2,
            children: [
              for (final (key, label, selected, onTap) in chips)
                FittinChip(key: Key(key), label: label, selected: selected, onTap: onTap),
            ],
          );
      Widget help(String key) => Padding(
        padding: const EdgeInsets.only(bottom: Space.x1),
        child: Text(s.es(key), style: context.type.label.copyWith(color: context.tokens.fgMuted)),
      );
      return [
        SectionLabel(s.es('turns'), top: 0),
        help('turnsHelp'),
        chips([
          for (final label in [null, 'A', 'B', 'C', 'D'])
            (
              'turns-$label',
              label ?? s.es('none'),
              slot.superset == label,
              () => _slot((slot) => slot.copyWith(superset: () => label)),
            ),
        ]),
        SectionLabel(s.es('tier'), top: Space.x5),
        help('tierHelp'),
        chips([
          for (final label in {null, 'T1', 'T2', 'T3', tier})
            (
              'tier-$label',
              label ?? s.es('none'),
              tier == label,
              () => _slot((slot) => slot.copyWith(tier: () => label)),
            ),
        ]),
        SectionLabel(s.es('equipment'), top: Space.x5),
        help('equipmentHelp'),
        chips([
          for (final kind in [null, ...equipmentKinds])
            (
              'equipment-$kind',
              kind == null ? s.es('auto') : equipmentText(s, kind),
              slot.equipment == kind,
              () => _slot((slot) => slot.copyWith(equipment: () => kind)),
            ),
        ]),
        const SizedBox(height: Space.x2),
      ];
    });
  }
}

/// What a max is: "5RM, asked before the start", or "90% of Deadlift".
String liftWords(Strings s, PlanDraft draft, LiftForm lift) => switch (lift.max) {
  LiftMaxFormOfLift(lift: final other, :final percent) => s.es('lineOfMax', {
    'pct': number1(percent),
    'max': liftName(draft.lift(other)?.name.text ?? '—'),
  }),
  LiftMaxFormOwn(:final kind) => shortKind(s, kind).trim(),
  _ => '',
};

/// Seconds as a clock with − and + of 15.
class _ClockRow extends StatelessWidget {
  const _ClockRow({required this.label, required this.seconds, required this.onChanged});

  final String label;
  final int seconds;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: Targets.gym),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: context.type.body.copyWith(color: context.tokens.fgDim)),
        ),
        SmallStepper(
          value: clock(seconds),
          width: 76,
          minusLabel: context.s.t('less'),
          plusLabel: context.s.t('more'),
          onMinus: seconds > 15 ? () => onChanged(seconds - 15) : null,
          onPlus: () => onChanged(seconds + 15),
        ),
      ],
    ),
  );
}
