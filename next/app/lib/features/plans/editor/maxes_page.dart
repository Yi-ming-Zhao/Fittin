/// The maxes a plan takes percentages of: what the lifter enters before the start, and
/// those that are a share of another one.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../pick_exercises_screen.dart';
import '../plans_strings.dart';
import 'choice_card.dart';
import 'editor_frame.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'exercise_sheets.dart' show liftWords;
import 'plan_draft.dart';
import 'plan_editor.dart';
import 'slot_changes.dart';

class MaxesPage extends StatelessWidget {
  const MaxesPage({super.key, required this.editor});

  final PlanEditor editor;

  /// The exercises with percentages of [lift], each name once.
  static List<String> _users(PlanDraft draft, LiftForm lift) => {
    for (final (_, slot) in draft.slots)
      if (slot.lift == lift.id) slot.name.text,
    for (final other in draft.base.lifts)
      if (other.max case LiftMaxFormOfLift(lift: final of) when of == lift.id) other.name.text,
    for (final track in draft.base.tracks)
      if (track.start case StartFormOfMax(lift: final of) when of == lift.id)
        trackName(draft, track.id),
  }.toList();

  Future<void> _add(BuildContext context) async {
    final chosen = await pickOneExercise(
      context,
      title: editor.s.es('addMax'),
      eyebrow: editor.s.es('maxes'),
    );
    if (chosen == null || editor.draft!.lift(chosen.id) != null) return;
    editor.change(
      (draft) => draft.withBase(
        (base) => base.copyWith(
          lifts: [
            ...base.lifts,
            LiftForm(
              id: chosen.id,
              name: typedText(chosen.name),
              max: LiftMaxFormOwn(kind: usualKind(draft)),
            ),
          ],
        ),
      ),
    );
  }

  void _lift(LiftForm lift) => editor.change(
    (draft) => draft.withBase(
      (base) =>
          base.copyWith(lifts: [for (final one in base.lifts) one.id == lift.id ? lift : one]),
    ),
  );

  void _open(BuildContext context, String id) => showFittinSheet<void>(
    context,
    title: liftName(editor.draft!.lift(id)!.name.text),
    eyebrow: editor.s.es('maxes'),
    builder: (_) => ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final s = context.s;
        final draft = editor.draft!;
        final lift = draft.lift(id);
        if (lift == null) return const SizedBox.shrink();
        final others = [...draft.base.lifts.where((one) => one.id != id)];
        final users = _users(draft, lift);
        final max = lift.max;
        Widget own(String key, MaxKind kind) => ChoiceCard(
          key: Key('kind-$key'),
          title: s.es('kind_$key'),
          sub: s.es('kind_${key}_sub'),
          selected: max == LiftMaxFormOwn(kind: kind),
          onTap: () => _lift(lift.copyWith(max: LiftMaxFormOwn(kind: kind))),
        );
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              own('one', const MaxKindOneRepMax()),
              own('five', const MaxKindFiveRepMax()),
              own('tm', const MaxKindTrainingMax()),
              if (others.isNotEmpty)
                ChoiceCard(
                  key: const Key('kind-share'),
                  title: s.es('kind_share'),
                  sub: s.es('kind_share_sub'),
                  selected: max is LiftMaxFormOfLift,
                  onTap: () {
                    if (max is LiftMaxFormOfLift) return;
                    _lift(
                      lift.copyWith(max: LiftMaxFormOfLift(lift: others.first.id, percent: 90)),
                    );
                  },
                  children: [
                    if (max case LiftMaxFormOfLift(lift: final of, :final percent)) ...[
                      Wrap(
                        spacing: Space.x2,
                        children: [
                          for (final one in others)
                            FittinChip(
                              label: liftName(one.name.text),
                              selected: one.id == of,
                              onTap: () => _lift(
                                lift.copyWith(
                                  max: LiftMaxFormOfLift(lift: one.id, percent: percent),
                                ),
                              ),
                            ),
                        ],
                      ),
                      NumberRow(
                        label: liftWords(s, draft, lift),
                        value: percent,
                        unit: '%',
                        step: 2.5,
                        least: 2.5,
                        most: 200,
                        onChanged: (percent) => _lift(
                          lift.copyWith(
                            max: LiftMaxFormOfLift(lift: of, percent: percent),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: Space.x2),
              if (users.isEmpty)
                SettingsRow(
                  key: const Key('max-delete'),
                  icon: Icons.delete_outline_rounded,
                  label: s.es('deleteMax'),
                  danger: true,
                  chevron: false,
                  onTap: () {
                    Navigator.of(context).pop();
                    editor.change(
                      (draft) => draft.withBase(
                        (base) =>
                            base.copyWith(lifts: [...base.lifts.where((one) => one.id != id)]),
                      ),
                      undo: s.es('deleted', {'name': liftName(lift.name.text)}),
                    );
                  },
                )
              else
                Text(
                  s.es('maxUsedBy', {'names': users.join(s.ps('names'))}),
                  style: context.type.label.copyWith(color: context.tokens.fgMuted),
                ),
            ],
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editor,
    builder: (context, _) {
      final s = context.s;
      final draft = editor.draft;
      if (draft == null) return const SizedBox.shrink();
      final lifts = draft.base.lifts;
      final problems = editor.shownProblems.where((one) => one.isMax);
      return EditorPage(
        editor: editor,
        crumbs: [
          Crumb(s.es('plan'), () => Navigator.of(context).pop(), icon: Icons.layers_outlined),
        ],
        slivers: [
          inPage(Text(s.es('maxes'), style: context.type.display)),
          inPage(
            Padding(
              padding: const EdgeInsets.only(top: Space.x2, bottom: Space.x4),
              child: Text(
                s.es('maxesHelp'),
                style: context.type.body.copyWith(color: context.tokens.fgDim),
              ),
            ),
          ),
          for (final problem in problems)
            inPage(
              ProblemLine(
                problems: [problem],
                onTap: (problem) {
                  final at = problem.place.lift;
                  if (at != null) _open(context, lifts[at].id);
                },
              ),
            ),
          if (lifts.isNotEmpty)
            inPage(
              Padding(
                padding: const EdgeInsets.only(bottom: Space.cardGap),
                child: RowGroup(
                  children: [
                    for (final lift in lifts)
                      SettingsRow(
                        key: Key('lift-${lift.id}'),
                        label: liftName(lift.name.text),
                        sub: _users(draft, lift).isEmpty ? s.es('maxUnused') : null,
                        value: liftWords(s, draft, lift),
                        onTap: () => _open(context, lift.id),
                      ),
                  ],
                ),
              ),
            ),
          inPage(
            AddCard(key: const Key('add-max'), label: s.es('addMax'), onTap: () => _add(context)),
          ),
        ],
      );
    },
  );
}
