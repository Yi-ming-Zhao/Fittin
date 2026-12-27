/// One exercise: what it trains, how it is done and loaded, when it was done last and which
/// programs have it. One of the lifter's own can be changed and deleted; any can be copied.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/exercise_words.dart';
import '../../widgets/warm_up_switch.dart';
import '../plans/plan_detail_screen.dart';
import '../summary/summary_screen.dart';
import 'exercise_editor_screen.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key, required this.id});

  final String id;

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  ExerciseView? _view;
  ExerciseUse? _use;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final read = await readFor(
      app,
      () async => (await app.core.exercise(widget.id), await app.core.exerciseUse(widget.id)),
    );
    if (read == null || !mounted) return;
    setState(() {
      final (values, failure) = read;
      _failure = failure;
      if (values == null) return;
      _view = values.$1;
      _use = values.$2;
    });
  }

  Future<void> _edit() async {
    await openPage<String>(context, ExerciseEditorScreen(id: widget.id, form: _view!.form));
    if (mounted) await _load();
  }

  Future<void> _copy() async {
    final view = _view!;
    final s = context.appRead.s;
    String named(String name) => name.isEmpty ? name : s.ms('copyOf', {'name': name});
    final made = await openPage<String>(
      context,
      ExerciseEditorScreen(
        copiedFrom: widget.id,
        form: view.form.copyWith(nameEn: named(view.form.nameEn), nameZh: named(view.form.nameZh)),
      ),
    );
    if (made != null && mounted) {
      await Navigator.of(context)
          .pushReplacement(MaterialPageRoute<void>(builder: (_) => ExerciseScreen(id: made)));
    }
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final view = _view!;
    final gone = await app.attempt(() => app.core.deleteExercise(widget.id));
    if (gone == null || !mounted) return;
    Navigator.of(context).pop();
    app.say(
      app.s.ms('exerciseDeleted', {'name': view.card.name}),
      action: app.s.t('undo'),
      // Saving it again brings it back.
      onAction: () => app.attempt(() => app.core.saveExercise(widget.id, view.form)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final view = _view;
    final use = _use;
    final failure = _failure;
    if (failure != null || view == null || use == null) {
      return PageScaffold(
        layout: PageLayout.detail,
        children: [
          ScreenHeader(back: true, eyebrow: s.ms('exercises'), title: ''),
          if (failure != null)
            PageFailure(title: s.ms('errExercise'), failure: failure, onRetry: _load)
          else ...[
            const SkeletonCard(lines: [0.4, 0.8], height: 120),
            const SizedBox(height: Space.cardGap),
            const SkeletonCard(lines: [0.4, 0.6, 0.7], height: 200),
          ],
        ],
      );
    }
    final card = view.card;
    final own = card.own;
    final other = s.zh ? view.form.nameEn : view.form.nameZh;
    final also = [
      if (other.isNotEmpty && other != card.fullName) other,
      if (card.name != card.fullName) card.name,
      ...view.aliases,
    ];
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: own ? s.ms('ownExercise') : s.equipment(card.equipment),
          title: card.fullName,
          subtitle: also.take(4).join(' · '),
          trailing: [
            if (own)
              GlassIconButton(
                key: const Key('exercise-edit'),
                icon: Icons.edit_outlined,
                tooltip: s.ms('edit'),
                onPressed: _edit,
              )
            else
              GlassIconButton(
                key: const Key('exercise-copy'),
                icon: Icons.copy_rounded,
                tooltip: s.ms('copyAsOwn'),
                onPressed: _copy,
              ),
          ],
        ),
        _Muscles(form: view.form),
        const SizedBox(height: Space.cardGap),
        _Facts(form: view.form),
        if (view.warmUps != null) ...[
          const SizedBox(height: Space.cardGap),
          WarmUpSwitch(exercise: widget.id),
        ],
        SectionLabel(
          s.t('lastTime'),
          trailing: use.workouts == 0 ? null : s.mn('timesDone', use.workouts),
        ),
        _Last(use: use, onOpened: _load),
        if (use.programs.isNotEmpty) ...[
          SectionLabel(s.ms('usedIn')),
          RowGroup(
            children: [
              for (final program in use.programs)
                SettingsRow(
                  key: Key('used-${program.id}'),
                  label: program.name,
                  sub: s.zh ? program.days.join('、') : program.days.join(', '),
                  value: program.active ? s.ms('active') : null,
                  onTap: () => openPage<void>(context, PlanDetailScreen(id: program.id)),
                ),
            ],
          ),
        ],
        if (own) ...[
          const SizedBox(height: Space.section),
          RowGroup(
            children: [
              SettingsRow(
                key: const Key('exercise-copy'),
                icon: Icons.copy_rounded,
                label: s.ms('copyAsOwn'),
                sub: view.copiedFrom == null
                    ? null
                    : s.ms('copiedFrom', {'name': view.copiedFrom!.name}),
                chevron: false,
                onTap: _copy,
              ),
              SettingsRow(
                key: const Key('exercise-delete'),
                icon: Icons.delete_outline_rounded,
                label: s.ms('deleteExercise'),
                sub: s.ms('deleteExerciseSub'),
                danger: true,
                chevron: false,
                onTap: _delete,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// What it trains first of all, and what else.
class _Muscles extends StatelessWidget {
  const _Muscles({required this.form});

  final ExerciseForm form;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      highlight: true,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(s.ms('trains')),
                    const SizedBox(height: 6),
                    Text(s.musclesOf(form.primary), style: type.title),
                  ],
                ),
              ),
              const SizedBox(width: Space.x3),
              EquipmentGlyph(form.equipment, size: 40, color: t.accent),
            ],
          ),
          if (form.secondary.isNotEmpty) ...[
            const SizedBox(height: Space.x2),
            Text(
              s.ms('trainsToo', {'muscles': s.musclesOf(form.secondary)}),
              style: type.body.copyWith(color: t.fgDim),
            ),
          ],
        ],
      ),
    );
  }
}

/// How it is done and loaded, two facts in a row. What is as usual is not said.
class _Facts extends StatelessWidget {
  const _Facts({required this.form});

  final ExerciseForm form;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final rounded = form.load is! LoadMeaningBodyweight && form.load is! LoadMeaningBandResistance;
    final byGym = form.equipment is EquipmentKindBarbell || form.equipment is EquipmentKindDumbbell;
    final facts = [
      (
        s.ms('fEquipment'),
        form.variation == null ? s.equipment(form.equipment) : s.variation(form.variation!),
      ),
      (s.ms('fMovement'), s.movement(form.movement)),
      (s.ms('fLoad'), s.loadMeaning(form.load)),
      if (rounded)
        (
          s.ms('fStep'),
          byGym && form.variation == null ? s.ms('stepByGym') : weightText(form.step),
        ),
      (s.ms('fPosition'), s.position(form.position)),
      if (form.laterality is! LateralityBilateral) (s.ms('fSides'), s.laterality(form.laterality)),
      if (form.grip is! GripStandard) (s.ms('fGrip'), s.grip(form.grip)),
      if (form.measurement is! MeasurementRepetitions)
        (s.ms('fCounted'), s.measurement(form.measurement)),
      if (form.techniques.isNotEmpty)
        (s.ms('fDetails'), s.listed(form.techniques.map(s.technique))),
      if (form.tags.isNotEmpty) (s.ms('fTags'), form.tags.join(s.zh ? '、' : ', ')),
    ];
    return FittinCard(
      child: Column(
        children: [
          for (var i = 0; i < facts.length; i += 2) ...[
            if (i > 0) const SizedBox(height: Space.x4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Fact(facts[i].$1, facts[i].$2)),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: i + 1 < facts.length
                      ? _Fact(facts[i + 1].$1, facts[i + 1].$2)
                      : const SizedBox(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: Space.x1),
        Text(value, style: context.type.body),
      ],
    ),
  );
}

class _Last extends StatelessWidget {
  const _Last({required this.use, required this.onOpened});

  final ExerciseUse use;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final last = use.last;
    if (last == null) {
      return FittinCard(
        child: Text(s.ms('neverDone'), style: type.body.copyWith(color: t.fgDim)),
      );
    }
    return FittinCard(
      key: const Key('exercise-last'),
      onTap: () async {
        await openPage<void>(
          context,
          SummaryScreen(workoutId: last.workout, mode: SummaryMode.record),
        );
        onOpened();
      },
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last.sets.isEmpty ? '—' : shortSets(s, last.sets).join(' · '),
                  style: type.numInline.copyWith(height: 1.4),
                ),
                const SizedBox(height: Space.x1),
                Text(
                  '${dateText(s, last.at)} · ${workoutTitle(s, last.title)}',
                  style: type.label.copyWith(color: t.fgDim),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 22, color: t.fgFaint),
        ],
      ),
    );
  }
}
