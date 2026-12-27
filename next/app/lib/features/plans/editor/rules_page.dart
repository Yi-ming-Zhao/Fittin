/// The rules of a working weight as they are: steps, and what is done after a workout at
/// each of them. The short list of patterns covers most plans; this is for the others.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/format.dart';
import '../../../app/ids.dart';
import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import '../plan_words.dart' show Move;
import '../plans_widgets.dart';
import 'choice_card.dart';
import 'day_page.dart' show PlaceIsGone;
import 'editor_frame.dart';
import 'editor_strings.dart';
import 'editor_words.dart';
import 'plan_draft.dart';
import 'plan_editor.dart';

class RulesPage extends StatelessWidget {
  const RulesPage({super.key, required this.editor, required this.at});

  final PlanEditor editor;
  final SlotAt at;

  void _stages(List<StageForm> Function(List<StageForm>) change, {String? undo}) =>
      editor.change((draft) {
        final track = draft.track(draft.slot(at)!.track)!;
        return draft.withTrack(track.copyWith(stages: change(track.stages)));
      }, undo: undo);

  /// The rules of a step, or of the exercise itself without [stage].
  void _rules(int? stage, List<RuleForm> Function(List<RuleForm>) change, {String? undo}) {
    if (stage == null) {
      return editor.change(
        (draft) => draft.withSlot(at, (slot) => slot.copyWith(rules: change(slot.rules))),
        undo: undo,
      );
    }
    _stages(
      (stages) =>
          replaced(stages, stage, stages[stage].copyWith(rules: change(stages[stage].rules))),
      undo: undo,
    );
  }

  void _openRule(BuildContext context, int? stage, int rule) => showFittinSheet<void>(
    context,
    title: editor.s.es('rule'),
    eyebrow: editor.draft!.slot(at)!.name.text,
    tall: true,
    builder: (_) => _RuleSheet(
      editor: editor,
      at: at,
      stage: stage,
      rule: rule,
      onChanged: (changed) => _rules(stage, (rules) => replaced(rules, rule, changed)),
      onDelete: () => _rules(
        stage,
        (rules) => without(rules, rule),
        undo: editor.s.es('deleted', {'name': editor.s.es('rule')}),
      ),
      onUp: rule == 0 ? null : () => _rules(stage, (rules) => moved(rules, rule, rule - 1)),
    ),
  );

  void _addRule(BuildContext context, int? stage, List<RuleForm> now) {
    _rules(
      stage,
      (rules) => [
        ...rules,
        RuleForm(
          when: [rules.isEmpty ? const ConditionAllSetsDone() : const ConditionAlways()],
          then: [
            if (rules.isEmpty)
              ActionFormAdd(
                weight: Weight(value: isKg(editor.app.unit) ? 2.5 : 5, unit: editor.app.unit),
              ),
          ],
        ),
      ],
    );
    _openRule(context, stage, now.length);
  }

  void _stageOptions(BuildContext context, PlanDraft draft, TrackForm track, int stage) {
    final s = editor.s;
    final name = stageName(s, draft, track, stage);
    showRows(
      context,
      title: s.es('stepN', {'n': stage + 1}),
      eyebrow: name,
      rows: [
        RowOf(Icons.edit_rounded, s.es('rename'), () async {
          final text = await showTextSheet(
            context,
            title: s.es('rename'),
            eyebrow: name,
            text: track.stages[stage].name.text,
            hint: name,
          );
          if (text == null) return;
          _stages(
            (stages) => replaced(
              stages,
              stage,
              stages[stage].copyWith(name: stages[stage].name.copyWith(text: text)),
            ),
          );
        }, more: true),
        RowOf(Icons.control_point_duplicate_rounded, s.es('duplicate'), () => _copyStage(stage)),
        if (stage > 0)
          RowOf(
            Icons.arrow_upward_rounded,
            s.es('moveUp'),
            () => _stages((stages) => moved(stages, stage, stage - 1)),
          ),
        if (stage < track.stages.length - 1)
          RowOf(
            Icons.arrow_downward_rounded,
            s.es('moveDown'),
            () => _stages((stages) => moved(stages, stage, stage + 1)),
          ),
        if (track.stages.length > 1)
          RowOf(
            Icons.delete_outline_rounded,
            s.es('delete'),
            () => _stages(
              (stages) => without(stages, stage),
              undo: s.es('deleted', {
                'name': s.es('stepN', {'n': stage + 1}),
              }),
            ),
            danger: true,
          ),
      ],
    );
  }

  void _copyStage(int stage) => _stages(
    (stages) => inserted(stages, stage + 1, [
      stages[stage].copyWith(id: 'stage-${newId()}', name: typedText('')),
    ]),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editor,
    builder: (context, _) {
      final s = context.s;
      final draft = editor.draft;
      final slot = draft?.slot(at);
      final track = draft?.track(slot?.track);
      if (draft == null || slot == null || track == null && slot.rules.isEmpty) {
        return const PlaceIsGone();
      }
      final problems = editor.shownProblems.where((one) => one.slot == at);
      void up(int levels) {
        final navigator = Navigator.of(context);
        for (var i = 0; i < levels; i++) {
          navigator.pop();
        }
      }

      return EditorPage(
        editor: editor,
        crumbs: [
          Crumb(s.es('plan'), () => up(3), icon: Icons.layers_outlined),
          Crumb(dayName(s, draft.day(at.day)!, at.day.day), () => up(2)),
          Crumb(slot.name.text, () => up(1)),
        ],
        slivers: [
          inPage(Text(s.es('ownRules'), style: context.type.display)),
          inPage(
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: Text(
                s.es('rulesHelp'),
                style: context.type.body.copyWith(color: context.tokens.fgDim),
              ),
            ),
          ),
          for (final problem in problems.where((one) => one.place.rule != null))
            inPage(
              ProblemLine(
                problems: [problem],
                onTap: (problem) => _openRule(context, problem.place.stage, problem.place.rule!),
              ),
            ),
          if (slot.rules.isNotEmpty)
            inPage(
              _StageCard(
                title: s.es('rulesHere'),
                sub: s.es('rulesHereSub'),
                moves: [
                  for (final (i, rule) in slot.rules.indexed)
                    ruleMove(
                      s,
                      draft,
                      rule,
                      before: i == 0 ? null : slot.rules[i - 1],
                      track: track,
                    ),
                ],
                onRule: (rule) => _openRule(context, null, rule),
                onAdd: () => _addRule(context, null, slot.rules),
              ),
            ),
          for (final (i, stage) in (track?.stages ?? const <StageForm>[]).indexed)
            inPage(
              _StageCard(
                key: Key('stage-${i + 1}'),
                title: track!.stages.length == 1
                    ? s.es('afterWorkout')
                    : s.es('stepName', {'n': i + 1, 'name': stageName(s, draft, track, i)}),
                sub: stage.groups.isEmpty
                    ? null
                    : workLines(
                        s,
                        draft,
                        slot,
                        stage.groups,
                      ).map((line) => '${line.sets} · ${line.load}').join('\n'),
                moves: [
                  for (final (r, rule) in stage.rules.indexed)
                    ruleMove(
                      s,
                      draft,
                      rule,
                      before: r == 0 ? null : stage.rules[r - 1],
                      track: track,
                      stage: i,
                    ),
                ],
                onRule: (rule) => _openRule(context, i, rule),
                onAdd: () => _addRule(context, i, stage.rules),
                onOptions: () => _stageOptions(context, draft, track, i),
              ),
            ),
          if (track != null)
            inPage(
              Padding(
                padding: const EdgeInsets.only(top: Space.cardGap),
                child: AddCard(
                  key: const Key('add-step'),
                  label: s.es('addStep'),
                  onTap: () => _copyStage(track.stages.length - 1),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    super.key,
    required this.title,
    required this.sub,
    required this.moves,
    required this.onRule,
    required this.onAdd,
    this.onOptions,
  });

  final String title;
  final String? sub;
  final List<Move> moves;
  final ValueChanged<int> onRule;
  final VoidCallback onAdd;
  final VoidCallback? onOptions;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.only(top: Space.cardGap),
      child: FittinCard(
        padding: const EdgeInsets.fromLTRB(Space.card, Space.x2, Space.x1, Space.x1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: type.heading),
                      if (sub case final sub?)
                        Text(sub, style: type.label.copyWith(color: t.fgMuted)),
                    ],
                  ),
                ),
                if (onOptions != null)
                  Pressable(
                    onTap: onOptions,
                    overlay: false,
                    haptic: Haptic.selection,
                    semanticLabel: s.es('optionsOf', {'name': title}),
                    excludeChildSemantics: true,
                    child: SizedBox.square(
                      dimension: Targets.min,
                      child: Icon(Icons.more_horiz_rounded, size: 22, color: t.fgMuted),
                    ),
                  )
                else
                  const SizedBox(height: Targets.min),
              ],
            ),
            for (final (i, move) in moves.indexed) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.only(right: Space.x3),
                  child: PlanDivider(),
                ),
              Pressable(
                key: Key('rule-${i + 1}'),
                onTap: () => onRule(i),
                haptic: Haptic.selection,
                pressedScale: 1,
                semanticLabel: move.text,
                excludeChildSemantics: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: Targets.gym),
                  padding: const EdgeInsets.only(top: Space.x2, bottom: Space.x2, right: Space.x3),
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Expanded(child: MoveLine(move)),
                      Icon(Icons.chevron_right_rounded, size: 20, color: t.fgFaint),
                    ],
                  ),
                ),
              ),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-Space.x3, 0),
                child: TextAction(
                  icon: Icons.add_rounded,
                  label: s.es('addRule'),
                  onPressed: onAdd,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One rule: when it holds, and what is done then.
class _RuleSheet extends StatelessWidget {
  const _RuleSheet({
    required this.editor,
    required this.at,
    required this.stage,
    required this.rule,
    required this.onChanged,
    required this.onDelete,
    required this.onUp,
  });

  final PlanEditor editor;
  final SlotAt at;
  final int? stage;
  final int rule;
  final ValueChanged<RuleForm> onChanged;
  final VoidCallback onDelete;
  final VoidCallback? onUp;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editor,
    builder: (context, _) {
      final draft = editor.draft!;
      final slot = draft.slot(at);
      final track = draft.track(slot?.track);
      final rules = stage == null ? slot?.rules : track?.stages.elementAtOrNull(stage!)?.rules;
      final now = rules?.elementAtOrNull(rule);
      if (now == null || slot == null) return const SizedBox.shrink();
      return _content(context, draft, slot, track, rules!, now);
    },
  );

  Widget _content(
    BuildContext context,
    PlanDraft draft,
    SlotForm slot,
    TrackForm? track,
    List<RuleForm> rules,
    RuleForm now,
  ) {
    final s = context.s;
    final unit = editor.app.unit;
    bool has<T>() => now.when.any((one) => one is T);
    // "Always" stands alone; the others can hold together.
    void toggle<T extends Condition>(T condition) => onChanged(
      now.copyWith(
        when: condition is ConditionAlways
            ? [condition]
            : has<T>()
            ? switch ([...now.when.where((one) => one is! T)]) {
                [] => const [ConditionAlways()],
                final left => left,
              }
            : [...now.when.where((one) => one is! ConditionAlways), condition],
      ),
    );
    void change<T extends Condition>(T condition) =>
        onChanged(now.copyWith(when: [for (final one in now.when) one is T ? condition : one]));
    Widget chip(String key, bool selected, VoidCallback onTap, {String? label}) => FittinChip(
      key: Key('rule-$key'),
      label: label ?? s.es('rule_$key'),
      selected: selected,
      onTap: onTap,
    );
    Widget wrap(List<Widget> children) => Wrap(spacing: Space.x2, children: children);

    // A rule moves the weight in one way, may change the step, and may ask about a max.
    final weight = now.then
        .where((one) => one is! ActionFormGoToStage && one is! ActionFormRaiseMax)
        .firstOrNull;
    final step = now.then.whereType<ActionFormGoToStage>().firstOrNull;
    final raise = now.then.whereType<ActionFormRaiseMax>().firstOrNull;
    void then({
      ActionForm? Function()? weightTo,
      ActionFormGoToStage? Function()? stepTo,
      ActionFormRaiseMax? Function()? raiseTo,
    }) => onChanged(
      now.copyWith(
        then: [
          ?(weightTo == null ? weight : weightTo()),
          ?(stepTo == null ? step : stepTo()),
          ?(raiseTo == null ? raise : raiseTo()),
        ],
      ),
    );
    final by = switch (weight) {
      ActionFormAdd(:final weight) || ActionFormSubtract(:final weight) => weight,
      _ => Weight(value: isKg(unit) ? 2.5 : 5, unit: unit),
    };
    final own = [...draft.base.lifts.where((lift) => lift.max is LiftMaxFormOwn)];
    final lastReps = now.when.whereType<ConditionLastSetReps>().firstOrNull;
    final rpe = now.when.whereType<ConditionRpeAtMost>().firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MoveLine(
          ruleMove(
            s,
            draft,
            now,
            before: rule == 0 ? null : rules[rule - 1],
            track: track,
            stage: stage ?? 0,
          ),
        ),
        const SizedBox(height: Space.x2),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SectionLabel(s.es('when'), top: Space.x4),
              wrap([
                chip('done', has<ConditionAllSetsDone>(), () {
                  toggle(const ConditionAllSetsDone());
                }),
                chip('missed', has<ConditionAnySetMissed>(), () {
                  toggle(const ConditionAnySetMissed());
                }),
                chip('top', has<ConditionTopOfRange>(), () {
                  toggle(const ConditionTopOfRange());
                }),
                chip('last', lastReps != null, () {
                  toggle(const ConditionLastSetReps(atLeast: 8));
                }),
                chip('planned', has<ConditionRpeAsPlanned>(), () {
                  toggle(const ConditionRpeAsPlanned());
                }),
                chip('rpe', rpe != null, () => toggle(const ConditionRpeAtMost(rpe: 8))),
                chip('total', has<ConditionTotalRepsDone>(), () {
                  toggle(const ConditionTotalRepsDone());
                }),
                chip('always', has<ConditionAlways>(), () => toggle(const ConditionAlways())),
              ]),
              if (lastReps != null)
                NumberRow(
                  label: s.es('rule_lastReps'),
                  value: lastReps.atLeast.toDouble(),
                  step: 1,
                  least: 1,
                  most: 99,
                  onChanged: (reps) => change(ConditionLastSetReps(atLeast: reps.round())),
                ),
              if (rpe != null)
                NumberRow(
                  label: s.es('rule_rpeMost'),
                  value: rpe.rpe,
                  step: 0.5,
                  least: 5,
                  most: 10,
                  onChanged: (rpe) => change(ConditionRpeAtMost(rpe: rpe)),
                ),
              if (track != null) ...[
                SectionLabel(s.es('thenWeight'), top: Space.x5),
                wrap([
                  chip('stays', weight == null, () => then(weightTo: () => null)),
                  chip('add', weight is ActionFormAdd, () {
                    then(weightTo: () => ActionFormAdd(weight: by));
                  }),
                  chip('subtract', weight is ActionFormSubtract, () {
                    then(weightTo: () => ActionFormSubtract(weight: by));
                  }),
                  chip('scale', weight is ActionFormScale, () {
                    then(weightTo: () => const ActionFormScale(percent: 90));
                  }),
                  chip('lifted', weight is ActionFormTakeLifted, () {
                    then(weightTo: () => const ActionFormTakeLifted(percent: 100));
                  }),
                ]),
                switch (weight) {
                  ActionFormAdd() => NumberRow.weight(
                    label: s.es('patAdd'),
                    weight: by,
                    step: isKg(by.unit) ? 0.5 : 1,
                    least: 0.5,
                    onChanged: (weight) => then(weightTo: () => ActionFormAdd(weight: weight)),
                  ),
                  ActionFormSubtract() => NumberRow.weight(
                    label: s.es('patLess'),
                    weight: by,
                    step: isKg(by.unit) ? 0.5 : 1,
                    least: 0.5,
                    onChanged: (weight) => then(weightTo: () => ActionFormSubtract(weight: weight)),
                  ),
                  ActionFormScale(:final percent) => NumberRow(
                    label: s.es('rule_scaleTo'),
                    value: percent,
                    unit: '%',
                    step: 2.5,
                    least: 2.5,
                    most: 200,
                    onChanged: (percent) => then(weightTo: () => ActionFormScale(percent: percent)),
                  ),
                  ActionFormTakeLifted(:final percent) => NumberRow(
                    label: s.es('rule_liftedTo'),
                    value: percent,
                    unit: '%',
                    step: 2.5,
                    least: 2.5,
                    most: 200,
                    onChanged: (percent) =>
                        then(weightTo: () => ActionFormTakeLifted(percent: percent)),
                  ),
                  _ => const SizedBox.shrink(),
                },
                if (track.stages.length > 1) ...[
                  SectionLabel(s.es('thenStep'), top: Space.x5),
                  wrap([
                    chip('same', step == null, () => then(stepTo: () => null)),
                    for (final (i, one) in track.stages.indexed)
                      if (i != stage)
                        chip(
                          'step-${i + 1}',
                          step?.stage == one.id,
                          () => then(stepTo: () => ActionFormGoToStage(stage: one.id)),
                          label: '${i + 1} · ${stageName(s, draft, track, i)}',
                        ),
                  ]),
                ],
              ],
              if (own.isNotEmpty) ...[
                SectionLabel(s.es('thenMax'), top: Space.x5),
                wrap([
                  chip('noMax', raise == null, () => then(raiseTo: () => null)),
                  for (final lift in own)
                    chip(
                      'max-${lift.id}',
                      raise?.lift == lift.id,
                      () => then(
                        raiseTo: () => ActionFormRaiseMax(lift: lift.id, by: raise?.by ?? by),
                      ),
                      label: '${liftName(lift.name.text)} ${maxWord(s, maxKind(draft, lift))}',
                    ),
                ]),
                if (raise != null)
                  NumberRow.weight(
                    label: s.es('patAdd'),
                    weight: raise.by,
                    step: isKg(raise.by.unit) ? 0.5 : 1,
                    least: 0.5,
                    onChanged: (by) => then(
                      raiseTo: () => ActionFormRaiseMax(lift: raise.lift, by: by),
                    ),
                  ),
              ],
              const SizedBox(height: Space.x5),
              RowGroup(
                children: [
                  if (onUp != null)
                    SettingsRow(
                      icon: Icons.arrow_upward_rounded,
                      label: s.es('ruleUp'),
                      sub: s.es('ruleUpSub'),
                      chevron: false,
                      onTap: () {
                        Navigator.of(context).pop();
                        onUp!();
                      },
                    ),
                  SettingsRow(
                    key: const Key('rule-delete'),
                    icon: Icons.delete_outline_rounded,
                    label: s.es('deleteRule'),
                    danger: true,
                    chevron: false,
                    onTap: () {
                      Navigator.of(context).pop();
                      onDelete();
                    },
                  ),
                ],
              ),
              const SizedBox(height: Space.x4),
            ],
          ),
        ),
      ],
    );
  }
}
