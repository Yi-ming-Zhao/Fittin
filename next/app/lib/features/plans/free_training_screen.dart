/// Training without a plan: pick exercises, set how much of each, start. Every exercise
/// comes with the sets of last time, so often there is nothing to change.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/open_workout.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_sheets.dart' show showRepsPad, showWeightPad;
import 'editor/editor_frame.dart';
import 'pick_exercises_screen.dart';
import 'plans_api.dart';
import 'plans_strings.dart';

/// Goes on with the free workout that is open, or lets the lifter put a new one together.
Future<void> openFreeTraining(BuildContext context) {
  final open = context.appRead.home?.open.where((card) => card.title.isEmpty).firstOrNull;
  if (open != null) return openSession(context, id: open.id);
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const FreeTrainingScreen()));
}

/// An exercise of the list, with what the lifter made of the suggestion.
class _Work {
  _Work(this.from) : work = from.work;

  final FreeSuggestion from;
  final key = UniqueKey();
  FreeExercise work;
}

/// What was put together and not started, for as long as the app is open.
final _kept = Expando<List<_Work>>();

class FreeTrainingScreen extends StatefulWidget {
  const FreeTrainingScreen({super.key});

  @override
  State<FreeTrainingScreen> createState() => _FreeTrainingScreenState();
}

class _FreeTrainingScreenState extends State<FreeTrainingScreen> {
  late final AppState _app = context.appRead;
  late final List<_Work> _list = _kept[_app] ??= [];
  bool _starting = false;

  /// Made once: Start pressed twice, or tried again, starts one workout.
  final _id = newId();

  @override
  void initState() {
    super.initState();
    if (_list.isEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _add());
  }

  Future<void> _add() async {
    if (!mounted) return;
    final s = _app.s;
    final cards = await pickExercises(
      context,
      title: s.ps(_list.isEmpty ? 'freeWhat' : 'freeAdd'),
      eyebrow: s.ps('free'),
    );
    if (cards.isEmpty || !mounted) return;
    Future<void> ask() async {
      final found = await _app.attempt(
        () => _app.core.freeSuggestions([
          for (final card in cards) ExerciseName(id: card.id, name: card.name),
        ]),
        retry: again(ask),
      );
      if (found == null || !mounted) return;
      setState(() => _list.addAll(found.map(_Work.new)));
    }

    await ask();
  }

  Future<void> _start() async {
    if (_starting) return;
    setState(() => _starting = true);
    final view = await _app.attempt(
      () => _app.core.startFree(_id, [for (final one in _list) one.work]),
      retry: again(_start),
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (view == null) return;
    HapticFeedback.lightImpact();
    _kept[_app] = null;
    Navigator.of(context).pop();
    await openSession(context, id: _id, view: view);
  }

  void _remove(_Work one) {
    final at = _list.indexOf(one);
    setState(() => _list.remove(one));
    _app.say(
      _app.s.ps('freeRemoved', {'name': one.work.exercise.name}),
      action: _app.s.t('undo'),
      onAction: () {
        _list.insert(at.clamp(0, _list.length), one);
        if (mounted) setState(() {});
      },
    );
  }

  Future<void> _sets(_Work one) async {
    final s = _app.s;
    final typed = await showRepsPad(
      context,
      title: s.ps('freeSets'),
      eyebrow: one.work.exercise.name,
      value: one.work.sets.toDouble(),
      unit: s.ps('freeSetsUnitN'),
      quick: [
        for (final sets in const [2, 3, 4, 5]) ('$sets', sets.toDouble()),
      ],
    );
    if (typed == null || typed < 1 || !mounted) return;
    setState(() => one.work = one.work.copyWith(sets: typed.round().clamp(1, 50)));
  }

  Future<void> _reps(_Work one) async {
    final s = _app.s;
    final timed = one.from.timed;
    final typed = await showRepsPad(
      context,
      title: s.ps(timed ? 'freeSeconds' : 'freeReps'),
      eyebrow: one.work.exercise.name,
      value: one.work.reps.toDouble(),
      unit: s.ps(timed ? 'freeSec' : 'freeRepsUnit'),
      quick: [
        for (final reps in timed ? const [30, 45, 60] : const [5, 8, 10, 12])
          ('$reps', reps.toDouble()),
      ],
    );
    if (typed == null || typed < 1 || !mounted) return;
    setState(() => one.work = one.work.copyWith(reps: typed.round().clamp(1, 3600)));
  }

  Future<void> _weight(_Work one) async {
    final s = _app.s;
    final now = one.work.weight;
    final last = one.from.work.weight;
    final unit = unitText(now?.unit ?? _app.unit);
    final typed = await showWeightPad(
      context,
      title: s.ps(one.from.perHand ? 'freeWeightEach' : 'freeWeight'),
      eyebrow: one.work.exercise.name,
      value: now?.value,
      unit: unit,
      quick: [
        if (last != null && unitText(last.unit) == unit)
          (s.ps('freeLast', {'w': number(last.value)}), last.value),
      ],
    );
    if (typed == null || !mounted) return;
    setState(() {
      one.work = one.work.copyWith(
        // Nothing: chosen while training.
        weight: () => typed.value <= 0
            ? null
            : Weight(
                value: typed.value,
                unit: typed.unit == 'lb' ? const WeightUnitLbs() : const WeightUnitKg(),
              ),
      );
    });
  }

  void _more(_Work one) {
    final s = _app.s;
    showRows(
      context,
      title: one.work.exercise.name,
      rows: [
        RowOf(
          Icons.delete_outline_rounded,
          s.ps('freeRemove'),
          () => _remove(one),
          key: const Key('free-remove'),
          danger: true,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final empty = _list.isEmpty;
    return PageScaffold.body(
      layout: PageLayout.detail,
      bottomBar: empty
          ? null
          : Padding(
              padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x4),
              child: PrimaryButton(
                key: const Key('free-start'),
                label: s.ps('freeStart'),
                icon: Icons.play_arrow_rounded,
                loading: _starting,
                onPressed: _start,
              ),
            ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, Space.x5, side, 0),
            sliver: SliverToBoxAdapter(
              child: ScreenHeader(
                back: true,
                title: s.ps('free'),
                subtitle: _app.home?.run == null ? null : s.ps('freeSub'),
                bottom: Space.x4,
              ),
            ),
          ),
          if (empty)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    FittinCard(
                      child: EmptyState(
                        icon: Icons.fitness_center_rounded,
                        title: s.ps('freeEmpty'),
                        body: s.ps('freeEmptyBody'),
                        action: s.ps('freeAdd'),
                        onAction: _add,
                        primary: true,
                      ),
                    ),
                    const SizedBox(height: Space.x2),
                    TextAction(
                      key: const Key('free-blank'),
                      label: s.ps('freeBlank'),
                      onPressed: _starting ? null : _start,
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: DragList(
                count: _list.length,
                itemKey: (i) => _list[i].key,
                onMove: (from, to) => setState(() => _list.insert(to, _list.removeAt(from))),
                builder: (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: _WorkCard(
                    number: i + 1,
                    one: _list[i],
                    onSets: () => _sets(_list[i]),
                    onReps: () => _reps(_list[i]),
                    onWeight: () => _weight(_list[i]),
                    grip: CardGrip(
                      index: i,
                      label: _list[i].work.exercise.name,
                      onTap: () => _more(_list[i]),
                    ),
                  ),
                ),
              ),
            ),
          if (!empty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 0, side, Space.x6),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    AddCard(key: const Key('free-add'), label: s.ps('freeAdd'), onTap: _add),
                    const SizedBox(height: Space.x4),
                    Text(
                      s.ps('freeHint'),
                      textAlign: TextAlign.center,
                      style: context.type.label.copyWith(color: t.fgMuted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One exercise: what was done last time, and today's sets, reps and weight.
class _WorkCard extends StatelessWidget {
  const _WorkCard({
    required this.number,
    required this.one,
    required this.onSets,
    required this.onReps,
    required this.onWeight,
    required this.grip,
  });

  final int number;
  final _Work one;
  final VoidCallback onSets;
  final VoidCallback onReps;
  final VoidCallback onWeight;
  final Widget grip;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final work = one.work;
    final last = one.from.lastTime;
    final when = one.from.lastTimeAt;
    final weight = work.weight;
    final unit = weight == null ? null : unitText(weight.unit);
    return FittinCard(
      key: Key('free-card-$number'),
      padding: const EdgeInsets.fromLTRB(Space.card, Space.x3, Space.x1, Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(work.exercise.name, style: type.heading),
                    const SizedBox(height: 2),
                    Text(
                      last.isEmpty || when == null
                          ? s.ps('freeFirst')
                          : [
                              s.ps('freeLastTime', {'date': shortDateText(s, at(when))}),
                              shortSets(s, last).join(' · '),
                            ].join('  '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
              ),
              grip,
            ],
          ),
          const SizedBox(height: Space.x3),
          Padding(
            padding: const EdgeInsets.only(right: Space.x3),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _Cell(
                    key: Key('free-sets-$number'),
                    value: '${work.sets}',
                    unit: s.pn('freeSetsUnit', work.sets),
                    label: s.ps('freeSets'),
                    onTap: onSets,
                  ),
                ),
                const SizedBox(width: Space.x2),
                Expanded(
                  flex: 3,
                  child: _Cell(
                    key: Key('free-reps-$number'),
                    value: '${work.reps}',
                    unit: s.ps(one.from.timed ? 'freeSec' : 'freeRepsUnit'),
                    label: s.ps(one.from.timed ? 'freeSeconds' : 'freeReps'),
                    onTap: onReps,
                  ),
                ),
                const SizedBox(width: Space.x2),
                Expanded(
                  flex: 4,
                  child: _Cell(
                    key: Key('free-weight-$number'),
                    value: weight == null ? null : weightNumber(weight),
                    unit: unit,
                    empty: s.ps('freeNoWeight'),
                    label: s.ps(one.from.perHand ? 'freeWeightEach' : 'freeWeight'),
                    onTap: onWeight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String weightNumber(Weight weight) => number(weight.value);

/// A number that opens a pad.
class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.value,
    this.unit,
    this.empty = '',
    required this.label,
    required this.onTap,
  });

  final String? value;
  final String? unit;

  /// What stands there without a value.
  final String empty;

  /// What it is, for screen readers.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final value = this.value;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      semanticLabel: '$label, ${value == null ? empty : [value, ?unit].join(' ')}',
      excludeChildSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.min),
        padding: const EdgeInsets.symmetric(horizontal: Space.x2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.inner),
          border: Border.all(color: t.border, width: hairline(context)),
        ),
        child: value == null
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(empty, style: type.label.copyWith(color: t.fgMuted)),
              )
            : BigNum(value, unit: unit, size: NumSize.inline, align: Alignment.center),
      ),
    );
  }
}
