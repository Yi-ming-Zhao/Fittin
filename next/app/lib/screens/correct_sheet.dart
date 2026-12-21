/// Correcting one set of a finished workout. The workout is not opened again: the
/// correction is a draft until the lifter has seen what it would change in the program,
/// and then applies it, or applies it and keeps the loads the program has now.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/ids.dart';
import '../app/state.dart';
import '../design/design.dart' hide RpeChips;
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'session_logic.dart';
import 'session_widgets.dart';

/// Answers the corrected workout, or null when nothing was applied.
Future<WorkoutView?> showCorrect(
  BuildContext context, {
  required WorkoutView view,
  required EntryView entry,
  required SetView set,
}) {
  return showSheet<WorkoutView>(
    context,
    title: context.s.t('correctTitle'),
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
  late final WeightUnit unit;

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
    if (logged != null && _same(logged, draft)) return null;
    return [ChangeRecord(set: set.id, done: draft)];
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
    final s = context.s;
    final result = await showPad(
      context,
      kind: PadKind.weight,
      title: s.t('padWeight'),
      line: _line,
      value: weight,
      unit: unitText(unit),
    );
    final value = result?.value;
    if (value == null || value < 0 || !mounted) return;
    weight = value;
    _changed();
  }

  Future<void> _typeReps() async {
    final s = context.s;
    final result = await showPad(
      context,
      kind: timed ? PadKind.seconds : PadKind.reps,
      title: s.t(timed ? 'padTime' : 'padReps'),
      line: _line,
      value: reps?.toDouble(),
      unit: timed ? 's' : s.t('repsUnit'),
    );
    final value = result?.value;
    if (value == null || value < 0 || !mounted) return;
    reps = value.round();
    _changed();
  }

  void _chooseRpe(double value) {
    rpe = rpe == value ? null : value;
    _changed();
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
    final p = context.tokens;
    final logged = set.done;
    final changes = this.changes;
    final differences = this.differences;
    final aim = aimText(s, set);
    final children = <Widget>[
      Muted('$_line · ${s.t('aimIs', {'aim': aim})}'),
      const SizedBox(height: 4),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${s.t('loggedAs')}: '),
            TextSpan(
              text: logged == null ? s.t('leftOut') : doneText(s, logged, timed: timed),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        style: TextStyle(fontSize: 15, color: p.fgDim, fontFeatures: tabular),
      ),
      const SizedBox(height: 8),
    ];
    if (!done) {
      children.add(
        BigButton(
          key: const Key('log-as-done'),
          icon: Icons.check_rounded,
          label: s.t('logAsDone'),
          quiet: true,
          onPressed: _logAsDone,
        ),
      );
    } else {
      if (weighted) {
        children.add(
          ValueRow(
            key: const Key('correct-weight'),
            compact: true,
            value: weight == null ? null : number(weight!),
            unit: unitText(unit),
            sub: '',
            less: s.t('lessWeight'),
            more: s.t('moreWeight'),
            type: s.t('typeWeight'),
            onLess: () => _stepWeight(-1),
            onMore: () => _stepWeight(1),
            onType: _typeWeight,
          ),
        );
      }
      children.addAll([
        ValueRow(
          key: const Key('correct-reps'),
          compact: true,
          value: reps?.toString(),
          unit: timed ? 's' : '',
          sub: timed ? '' : s.t('reps'),
          need: reps == null,
          less: s.t(timed ? 'lessTime' : 'fewerReps'),
          more: s.t(timed ? 'moreTime' : 'moreReps'),
          type: s.t(timed ? 'typeTime' : 'typeReps'),
          onLess: () => _stepReps(-1),
          onMore: () => _stepReps(1),
          onType: _typeReps,
        ),
        RpeChips(compact: true, value: rpe, onTap: _chooseRpe),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('mark-left-out'),
            onPressed: _markLeftOut,
            child: Text(s.t('markLeftOut')),
          ),
        ),
      ]);
    }
    children.add(const SizedBox(height: 8));
    if (changes == null) {
      children.add(_Preview(text: s.t('noChangeYet'), neutral: true));
    } else if (differences == null) {
      children.add(_Preview(text: s.t('checking'), neutral: true));
    } else if (differences.isEmpty) {
      children.addAll([
        _Preview(text: s.t('changesNoLoads')),
        const SizedBox(height: 10),
        BigButton(
          key: const Key('apply'),
          label: s.t('apply'),
          onPressed: applying ? null : () => _apply(keep: false),
        ),
      ]);
    } else {
      children.addAll([
        _Preview(
          key: const Key('would-change'),
          text: '${s.t('wouldChange')}:',
          lines: [for (final difference in differences) differenceText(s, difference)],
        ),
        const SizedBox(height: 10),
        BigButton(
          key: const Key('apply'),
          label: s.t('apply'),
          onPressed: applying ? null : () => _apply(keep: false),
        ),
        const SizedBox(height: 8),
        BigButton(
          key: const Key('keep-loads'),
          label: s.t('keepLoads'),
          quiet: true,
          onPressed: applying ? null : () => _apply(keep: true),
        ),
        const SizedBox(height: 4),
        Muted(s.t('keepLoadsSub'), size: 12.5),
      ]);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({super.key, required this.text, this.lines = const [], this.neutral = false});

  final String text;
  final List<String> lines;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final p = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: neutral ? p.surfaceHi : p.accentDim,
        borderRadius: BorderRadius.circular(12),
        border: neutral ? null : Border.all(color: p.accent.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!neutral) ...[
            Icon(Icons.info_outline_rounded, size: 20, color: p.accent),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14.5,
                    color: neutral ? p.fgDim : p.fg,
                    fontWeight: lines.isEmpty ? FontWeight.w500 : FontWeight.w700,
                  ),
                ),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '· $line',
                      style: TextStyle(fontSize: 14.5, color: p.fg, fontFeatures: tabular),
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
