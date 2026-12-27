/// Correcting one set of a finished workout. The workout is not opened again: the
/// correction is a draft until the lifter has seen what it would change in the program,
/// and then applies it, or applies it and keeps the loads the program has now.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_details.dart';
import '../../widgets/set_sheets.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import '../video/set_video_sheet.dart';

/// Answers the corrected workout, or null when nothing was applied.
Future<WorkoutView?> showCorrect(
  BuildContext context, {
  required WorkoutView view,
  required EntryView entry,
  required SetView set,
}) {
  final s = context.appRead.s;
  return showFittinSheet<WorkoutView>(
    context,
    title: s.t('correctTitle'),
    eyebrow: '${entry.exercise.name} · ${setLabel(s, entry, set)}',
    builder: (sheet) => SingleChildScrollView(
      child: CorrectSet(view: view, entry: entry, set: set),
    ),
  );
}

class CorrectSet extends StatefulWidget {
  const CorrectSet({super.key, required this.view, required this.entry, required this.set});

  final WorkoutView view;
  final EntryView entry;
  final SetView set;

  @override
  State<CorrectSet> createState() => _CorrectSetState();
}

class _CorrectSetState extends State<CorrectSet> {
  late bool done;
  double? weight;
  int? reps;
  double? rpe;
  late List<DropSet> drops = set.drops;
  late Observed observed = set.observed;
  late WeightUnit unit;

  /// What the program would do differently; null until the core answered.
  List<Difference>? differences;
  int _asked = 0;
  bool applying = false;

  /// Made once, so "Try again" after a failure does the same correction once.
  final String commandId = newId();

  SetView get set => widget.set;
  bool get timed => isTimed(set);
  bool get weighted =>
      set.done?.weight != null || set.aimWeight != null || needsWeight(widget.entry, set);

  @override
  void initState() {
    super.initState();
    final logged = set.done;
    unit =
        logged?.weight?.unit ??
        set.aimWeight?.unit ??
        targetWeight(set.planned?.target)?.unit ??
        context.appRead.unit;
    done = logged != null;
    weight = logged?.weight?.value;
    reps = logged?.reps;
    rpe = logged?.rpe;
  }

  /// The changes the draft makes, or null when it is what was logged.
  List<Change>? get changes {
    final logged = set.done;
    if (!done) return logged == null ? null : [ChangeClear(set: set.id)];
    final reps = this.reps;
    if (reps == null) return null;
    final weight = this.weight;
    final draft = DoneSet(
      weight: weighted && weight != null ? Weight(value: weight, unit: unit) : null,
      reps: reps,
      rpe: rpe,
    );
    final changes = [
      if (logged == null || !_same(logged, draft)) ChangeRecord(set: set.id, done: draft),
      if (!listEquals(drops, set.drops)) ChangeDrops(set: set.id, done: drops),
      if (observed != set.observed) ChangeObserve(set: set.id, observed: observed),
    ];
    return changes.isEmpty ? null : changes;
  }

  static bool _same(DoneSet a, DoneSet b) {
    final aw = a.weight, bw = b.weight;
    final weightSame = aw == null || bw == null ? aw == bw : sameWeight(aw, bw);
    return weightSame && a.reps == b.reps && a.rpe == b.rpe;
  }

  void _changed() {
    setState(() => differences = null);
    final changes = this.changes;
    if (changes == null) return;
    final asked = ++_asked;
    final app = context.appRead;
    unawaited(
      app
          .attempt(
            () => app.core.preview(workout: widget.view.id, changes: changes),
            retry: again(_changed),
          )
          .then((found) {
            if (!mounted || asked != _asked || found == null) return;
            setState(() => differences = found);
          }),
    );
  }

  void _logAsDone() {
    done = true;
    weight = set.aimWeight?.value ?? targetWeight(set.planned?.target)?.value;
    reps = set.aimReps;
    rpe = null;
    _changed();
  }

  void _markLeftOut() {
    done = false;
    _changed();
  }

  double get _weightStep => isKg(unit) ? 2.5 : 5;

  void _stepWeight(int by) {
    final now = weight ?? 0;
    weight = (now + by * _weightStep).clamp(0, 2000).toDouble();
    _changed();
  }

  void _stepReps(int by) {
    final step = timed ? 5 : 1;
    reps = ((reps ?? 0) + by * step).clamp(0, 10000);
    _changed();
  }

  String get _line => '${widget.entry.exercise.name} · ${setLabel(context.s, widget.entry, set)}';

  Future<void> _typeWeight() async {
    final result = await showWeightPad(
      context,
      title: context.s.t('padWeight'),
      eyebrow: _line,
      value: weight,
      unit: unitText(unit),
    );
    if (result == null || result.value < 0 || !mounted) return;
    unit = result.unit == 'lb' ? const WeightUnitLbs() : const WeightUnitKg();
    weight = result.value;
    _changed();
  }

  Future<void> _typeReps() async {
    final s = context.s;
    final value = await showRepsPad(
      context,
      title: s.t(timed ? 'padTime' : 'padReps'),
      eyebrow: _line,
      value: reps?.toDouble(),
      unit: timed ? s.ss('secsUnit') : s.t('repsUnit'),
    );
    if (value == null || value < 0 || !mounted) return;
    reps = value.round();
    _changed();
  }

  void _chooseRpe(double? value) {
    rpe = value;
    _changed();
  }

  Future<void> _editDrops() async {
    final next = await showDrops(context, line: _line, set: set, now: drops);
    if (next == null || !mounted) return;
    drops = next;
    _changed();
  }

  Future<void> _editObserved() async {
    final next = await showObserved(context, line: _line, now: observed);
    if (next == null || !mounted) return;
    observed = next;
    _changed();
  }

  Future<void> _pickRpe() async {
    final chosen = await showRpePicker(context, value: rpe);
    if (chosen != null && mounted) _chooseRpe(chosen.value);
  }

  Future<void> _apply({required bool keep}) async {
    final changes = this.changes;
    if (changes == null || applying) return;
    setState(() => applying = true);
    final app = context.appRead;
    final workout = widget.view.id;
    final corrected = await app.attempt(
      () => keep
          ? app.core.commandKeeping(workout: workout, id: commandId, changes: changes)
          : app.core.command(workout: workout, id: commandId, changes: changes),
      retry: again(() => _apply(keep: keep)),
    );
    if (!mounted) return;
    setState(() => applying = false);
    if (corrected != null) Navigator.of(context).pop(corrected);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final logged = set.done;
    final changes = this.changes;
    final differences = this.differences;
    final quiet = type.label.copyWith(color: t.fgMuted, fontFeatures: type.numInline.fontFeatures);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${s.t('loggedAs')}: '
          '${logged == null ? s.t('leftOut') : doneText(s, logged, timed: timed)}'
          ' · ${s.t('aimIs', {'aim': aimText(s, set)})}',
          style: quiet,
        ),
        const SizedBox(height: Space.x4),
        if (!done)
          SecondaryButton(
            key: const Key('log-as-done'),
            icon: Icons.check_rounded,
            label: s.t('logAsDone'),
            onPressed: _logAsDone,
          )
        else ...[
          if (weighted) ...[
            FittinStepper(
              key: const Key('correct-weight'),
              value: weight == null ? '—' : number(weight!),
              unit: weight == null ? null : unitText(unit),
              minusLabel: s.t('lessWeight'),
              plusLabel: s.t('moreWeight'),
              valueLabel: s.t('typeWeight'),
              onMinus: (weight ?? 0) <= 0 ? null : () => _stepWeight(-1),
              onPlus: () => _stepWeight(1),
              onTapValue: _typeWeight,
            ),
            const SizedBox(height: Space.x2),
          ],
          FittinStepper(
            key: const Key('correct-reps'),
            size: NumSize.stat,
            prefix: timed ? null : '×',
            value: reps?.toString() ?? '—',
            dim: reps == null,
            unit: timed ? s.ss('secsUnit') : null,
            minusLabel: s.t(timed ? 'lessTime' : 'fewerReps'),
            plusLabel: s.t(timed ? 'moreTime' : 'moreReps'),
            valueLabel: s.t(timed ? 'typeTime' : 'typeReps'),
            onMinus: (reps ?? 0) <= 0 ? null : () => _stepReps(-1),
            onPlus: () => _stepReps(1),
            onTapValue: _typeReps,
          ),
          const SizedBox(height: Space.x4),
          Row(
            children: [
              const Expanded(child: Eyebrow('RPE')),
              Text(
                rpe == null ? s.ss('rpeAsk') : rpeMeaning(s, rpe!),
                style: type.label.copyWith(color: rpe == null ? t.fgMuted : t.fg),
              ),
            ],
          ),
          const SizedBox(height: Space.x2),
          RpeRuler(value: rpe, onChanged: _chooseRpe, onMore: _pickRpe),
          if (set.role is RoleWork) ...[
            const SizedBox(height: Space.x4),
            SetDetailRows(
              drops: drops,
              observed: observed,
              onDrops: _editDrops,
              onObserved: _editObserved,
              more: SetVideoRow(
                workout: widget.view.id,
                set: set.id,
                title: '${widget.entry.exercise.name} · ${setLabel(s, widget.entry, set)}',
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextAction(
              key: const Key('mark-left-out'),
              label: s.t('markLeftOut'),
              onPressed: _markLeftOut,
            ),
          ),
        ],
        const SizedBox(height: Space.x3),
        if (changes == null)
          Text(s.t('noChangeYet'), style: quiet)
        else if (differences == null)
          Text(s.t('checking'), style: quiet)
        else ...[
          WouldChange(
            key: differences.isEmpty ? null : const Key('would-change'),
            text: differences.isEmpty ? s.t('changesNoLoads') : '${s.t('wouldChange')}:',
            lines: [for (final difference in differences) differenceText(s, difference)],
          ),
          const SizedBox(height: Space.x4),
          PrimaryButton(
            key: const Key('apply'),
            label: s.t('apply'),
            onPressed: applying ? null : () => _apply(keep: false),
          ),
          if (differences.isNotEmpty) ...[
            const SizedBox(height: Space.x2),
            SecondaryButton(
              key: const Key('keep-loads'),
              label: s.t('keepLoads'),
              onPressed: applying ? null : () => _apply(keep: true),
            ),
            const SizedBox(height: Space.x2),
            Text(s.t('keepLoadsSub'), textAlign: TextAlign.center, style: quiet),
          ],
        ],
      ],
    );
  }
}

/// What a correction would change in the program.
class WouldChange extends StatelessWidget {
  const WouldChange({super.key, required this.text, this.lines = const []});

  final String text;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return FittinCard(
      selected: lines.isNotEmpty,
      padding: const EdgeInsets.all(Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text, style: type.body.copyWith(fontWeight: lines.isEmpty ? null : FontWeight.w600)),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(top: Space.x1),
              child: Text(
                line,
                style: type.body.copyWith(
                  color: t.fgDim,
                  fontFeatures: type.numInline.fontFeatures,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
