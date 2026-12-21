/// A workout being trained: the exercises with their sets, and the current set pinned at
/// the bottom. Every tap that changes the workout is one command; the answer is the whole
/// workout, which is what is shown.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/ids.dart';
import '../app/state.dart';
import '../design/design.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import '../widgets/why_sheet.dart';
import 'session_logic.dart';
import 'session_widgets.dart';
import 'shared.dart';
import 'summary_screen.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.workoutId, this.initial});

  final String workoutId;
  final WorkoutView? initial;

  @override
  State<SessionScreen> createState() => SessionState();
}

/// An offer to change the remaining sets like the one just changed.
typedef Offer = ({String set, Weight weight, List<String> ids});

class SessionState extends State<SessionScreen> {
  WorkoutView? view;

  /// The set the lifter tapped. Without one, the first open set is current.
  String? picked;

  /// The exercise shown open.
  String? openEntry;
  Offer? offer;

  /// RPE chosen for a set that is not done yet: it goes with the set when it is done.
  final rpe = <String, double?>{};

  /// One command at a time, each built from the newest workout.
  Future<void> _queue = Future.value();
  bool _leaving = false;
  final currentKey = GlobalKey();

  /// Kept, because [dispose] cannot look it up.
  late final AppState app;

  @override
  void initState() {
    super.initState();
    app = context.appRead;
    view = widget.initial;
    if (view == null) _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) app.device.keepAwake(true);
    });
  }

  @override
  void dispose() {
    app.device.keepAwake(false);
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await app.attempt(() => app.core.workout(widget.workoutId), retry: again(_load));
    if (loaded != null && mounted) setState(() => view = loaded);
  }

  // ---- What is current ----

  Found? get current {
    final view = this.view;
    if (view == null) return null;
    final found = findSet(view, picked);
    if (found != null && !found.entry.skipped) return found;
    final open = firstOpenOf(view);
    return open == null ? null : findSet(view, open.id);
  }

  void pick(String setId) {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null || found.entry.skipped) return;
    setState(() {
      picked = setId;
      openEntry = found.entry.id;
      offer = null;
    });
  }

  void openCard(EntryView entry) {
    final view = this.view;
    if (view == null) return;
    final now = current;
    final group = members(view, entry);
    setState(() {
      openEntry = entry.id;
      offer = null;
      if (now == null || !group.any((member) => member.id == now.entry.id)) {
        for (final member in group) {
          final open = firstOpen(member);
          if (open != null) {
            picked = open.id;
            break;
          }
        }
      }
    });
    _showCurrent();
  }

  void _showCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = currentKey.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.35,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  // ---- Sending ----

  /// Sends the changes [build] makes from the newest workout, after every command before
  /// it. Nothing is sent when it makes none.
  Future<WorkoutView?> send(FutureOr<List<Change>?> Function(WorkoutView view) build) {
    final done = Completer<WorkoutView?>();
    _queue = _queue.then((_) async {
      try {
        final view = this.view;
        if (view == null || !mounted) return done.complete(null);
        final changes = await build(view);
        if (changes == null || changes.isEmpty || !mounted) return done.complete(null);
        final next = await _command(view.id, newId(), changes);
        done.complete(next);
      } on Object catch (error, stack) {
        FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
        if (!done.isCompleted) done.complete(null);
      }
    });
    return done.future;
  }

  /// One command. Trying again after a failure sends it once more with the same id, after
  /// whatever was sent since.
  Future<WorkoutView?> _command(String workout, String id, List<Change> changes) async {
    final next = await app.attempt(
      () => app.core.command(workout: workout, id: id, changes: changes),
      retry: again(() => _queue = _queue.then((_) => _command(workout, id, changes))),
    );
    if (next != null && mounted) setState(() => view = next);
    return next;
  }

  // ---- The current set ----

  Future<void> stepWeight(String setId, Pick pick) async {
    String? exercise;
    final next = await send((view) async {
      final found = findSet(view, setId);
      if (found == null) return null;
      final set = found.set;
      final now = set.done?.weight ?? set.aimWeight;
      if (now == null) return null;
      exercise = found.entry.exercise.id;
      final loaded = await app.attempt(
        () => app.core.load(exercise: exercise!, wanted: now, pick: pick),
      );
      final weight = loaded?.weight;
      if (weight == null) {
        HapticFeedback.heavyImpact();
        return null;
      }
      return _weightChanges(set, weight);
    });
    if (next != null) _afterAim(next, setId);
  }

  Future<void> typeWeight(String setId) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    final weight = await _askWeight(found, message: null);
    if (weight == null) return;
    final next = await send((view) {
      final found = findSet(view, setId);
      return found == null ? null : _weightChanges(found.set, weight);
    });
    if (next != null) _afterAim(next, setId);
  }

  List<Change>? _weightChanges(SetView set, Weight weight) {
    final done = set.done;
    if (done != null) {
      if (done.weight != null && sameWeight(done.weight!, weight)) return null;
      return [
        ChangeRecord(
          set: set.id,
          done: DoneSet(weight: weight, reps: done.reps, rpe: done.rpe),
        ),
      ];
    }
    if (set.aimWeight != null && sameWeight(set.aimWeight!, weight)) return null;
    return [ChangeAim(set: set.id, weight: weight, reps: set.aimReps)];
  }

  /// After the weight of a set changed: offer the same for the remaining sets like it.
  void _afterAim(WorkoutView view, String setId) {
    final found = findSet(view, setId);
    final weight = found?.set.aimWeight;
    if (found == null || found.set.done != null || weight == null) return;
    final others = sameAfter(view, found.set, weight);
    setState(() {
      offer = others.isEmpty
          ? null
          : (set: setId, weight: weight, ids: [for (final o in others) o.id]);
    });
  }

  Future<void> answerOffer(bool yes) async {
    final offer = this.offer;
    setState(() => this.offer = null);
    if (!yes || offer == null) return;
    final next = await send((view) {
      return [
        for (final id in offer.ids)
          if (findSet(view, id) case final found? when found.set.done == null)
            ChangeAim(set: id, weight: offer.weight, reps: found.set.aimReps),
      ];
    });
    if (next != null) {
      app.say(app.s.t('setsChanged', {'n': offer.ids.length, 'w': weightText(offer.weight)}));
    }
  }

  Future<void> stepReps(String setId, int by) async {
    await send((view) {
      final found = findSet(view, setId);
      if (found == null) return null;
      final set = found.set;
      final step = isTimed(set) ? 5 * by : by;
      final now = set.done?.reps ?? set.aimReps;
      final int value;
      if (now == null) {
        final least =
            minReps(set.planned?.reps) ??
            (set.planned?.reps is RepsSeconds ? (set.planned!.reps as RepsSeconds).seconds : null);
        if (least == null) return null;
        value = by > 0 ? least : least - 1;
      } else {
        value = now + step;
      }
      return _repsChanges(set, value.clamp(0, isTimed(set) ? 3600 : 999));
    });
  }

  Future<void> typeReps(String setId) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    final reps = await _askReps(found, message: null);
    if (reps == null) return;
    await send((view) {
      final found = findSet(view, setId);
      return found == null ? null : _repsChanges(found.set, reps);
    });
  }

  List<Change>? _repsChanges(SetView set, int reps) {
    final done = set.done;
    if (done != null) {
      if (done.reps == reps) return null;
      return [
        ChangeRecord(
          set: set.id,
          done: DoneSet(weight: done.weight, reps: reps, rpe: done.rpe),
        ),
      ];
    }
    if (set.aimReps == reps) return null;
    return [ChangeAim(set: set.id, weight: set.aimWeight, reps: reps)];
  }

  Future<void> chooseRpe(String setId, double value) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    if (found.set.done == null) {
      setState(() => rpe[setId] = rpe[setId] == value ? null : value);
      return;
    }
    await send((view) {
      final found = findSet(view, setId);
      final done = found?.set.done;
      if (done == null) return null;
      final next = done.rpe == value ? null : value;
      return [
        ChangeRecord(
          set: setId,
          done: DoneSet(weight: done.weight, reps: done.reps, rpe: next),
        ),
      ];
    });
  }

  bool _recording = false;

  /// Done: records the set as it is aimed. A missing number is asked for first; nothing
  /// is made up.
  Future<void> doneTapped() async {
    final now = current;
    if (now == null || _recording) return;
    final view = this.view!;
    if (now.set.done != null) {
      final next = nextAfter(view, now.entry.id, now.set.id);
      if (next != null) {
        setState(() {
          picked = next.id;
          openEntry = findSet(view, next.id)?.entry.id;
          offer = null;
        });
        _showCurrent();
      }
      return;
    }
    _recording = true;
    try {
      app.device.unlockSound();
      var weight = now.set.aimWeight;
      if (weight == null && needsWeight(now.entry, now.set)) {
        weight = await _askWeight(now, message: app.s.t('needW'));
        if (weight == null) return;
      }
      var reps = now.set.aimReps;
      if (reps == null) {
        reps = await _askReps(now, message: _repsMessage(now.set));
        if (reps == null) return;
      }
      await record(now.set.id, weight: weight, reps: reps);
    } finally {
      _recording = false;
    }
  }

  String _repsMessage(SetView set) {
    final s = app.s;
    return switch (set.planned?.reps) {
      RepsAmrap(:final min) => s.t('needAmrap', {'min': min}),
      RepsRange(:final min, :final max) => s.t('needRange', {'min': min, 'max': max}),
      _ => s.t('needReps'),
    };
  }

  Future<void> record(String setId, {required Weight? weight, required int reps}) async {
    final chosen = rpe[setId];
    final next = await send((view) {
      final found = findSet(view, setId);
      if (found == null || found.set.done != null) return null;
      return [
        ChangeRecord(
          set: setId,
          done: DoneSet(weight: weight, reps: reps, rpe: chosen),
        ),
      ];
    });
    if (next == null || !mounted) return;
    HapticFeedback.mediumImpact();
    final found = findSet(next, setId);
    if (found == null) return;
    final following = nextAfter(next, found.entry.id, setId);
    setState(() {
      rpe.remove(setId);
      offer = null;
      picked = following?.id;
      openEntry = following == null ? found.entry.id : findSet(next, following.id)?.entry.id;
      justDone = setId;
    });
    final seconds = following == null ? 0 : restAfter(next, found.entry, found.set);
    if (seconds > 0) {
      app.startRest(next.id, seconds, set: setId);
    } else {
      app.stopRest();
    }
    _showCurrent();
  }

  /// The set just recorded, to flash it.
  String? justDone;

  Future<Weight?> _askWeight(Found found, {required String? message}) async {
    final s = app.s;
    final set = found.set;
    final unit = set.aimWeight?.unit ?? set.done?.weight?.unit ?? app.unit;
    final chips = <(double, String)>[];
    final suggested = targetWeight(set.planned?.target);
    if (suggested != null && suggested.unit == unit) {
      chips.add((suggested.value, s.t('suggestedW', {'w': weightText(suggested)})));
    }
    final last = lastWeight(found.entry, set);
    if (last != null && last.unit == unit && (suggested == null || !sameWeight(last, suggested))) {
      chips.add((last.value, s.t('lastW', {'w': weightText(last)})));
    }
    final result = await showPad(
      context,
      kind: PadKind.weight,
      title: s.t('padWeight'),
      line: '${found.entry.exercise.name} · ${setLabel(s, found.entry, set)}',
      message: message,
      value: set.done?.weight?.value ?? set.aimWeight?.value,
      unit: unitText(unit),
      chips: chips,
    );
    final value = result?.value;
    if (value == null || value < 0) return null;
    return Weight(value: value, unit: unit);
  }

  Future<int?> _askReps(Found found, {required String? message}) async {
    final s = app.s;
    final set = found.set;
    final timed = isTimed(set);
    final reps = set.planned?.reps;
    final chips = <(double, String)>[
      if (reps is RepsAmrap)
        for (var n = reps.min; n <= reps.min + 4; n++) (n.toDouble(), '$n'),
      if (reps is RepsRange)
        for (var n = reps.min; n <= reps.max && n <= reps.min + 6; n++) (n.toDouble(), '$n'),
    ];
    final result = await showPad(
      context,
      kind: timed ? PadKind.seconds : PadKind.reps,
      title: s.t(timed ? 'padTime' : 'padReps'),
      line: '${found.entry.exercise.name} · ${setLabel(s, found.entry, set)}',
      message: message,
      value: (set.done?.reps ?? set.aimReps)?.toDouble(),
      unit: timed ? 's' : s.t('repsUnit'),
      chips: chips,
    );
    final value = result?.value;
    if (value == null || value < 0) return null;
    return value.round();
  }

  void showWhyOf(String setId) {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    showWhy(
      context,
      exercise: found.entry.exercise.name,
      setLabel: setLabel(app.s, found.entry, found.set),
      planned: found.set.planned,
      set: found.set,
    );
  }

  // ---- The workout ----

  Future<void> undo() async {
    final s = app.s;
    final rest = app.rest;
    final before = view;
    final next = await send((view) {
      final undo = view.undo;
      return undo == null ? null : [ChangeUndo(command: undo)];
    });
    if (next == null) {
      app.say(s.t('nothingToUndo'));
      return;
    }
    // A rest that a set started goes with the set.
    final set = rest?.set;
    if (rest != null &&
        rest.workout == next.id &&
        set != null &&
        findSet(next, set)?.set.done == null) {
      app.stopRest();
    }
    // A set that is not done any more is where the lifter goes on.
    final undone = before?.entries
        .expand((entry) => entry.sets)
        .where((set) => set.done != null && findSet(next, set.id)?.set.done == null)
        .firstOrNull;
    setState(() {
      offer = null;
      if (undone != null && findSet(next, undone.id) != null) {
        picked = undone.id;
        openEntry = findSet(next, undone.id)!.entry.id;
      } else if (findSet(next, picked) == null) {
        picked = null;
      }
    });
    app.say(s.t('undone'));
  }

  Future<void> finish() async {
    if (_leaving) return;
    final next = await send((view) => [const ChangeFinish()]);
    if (next == null || !mounted || next.status is! StatusFinished) return;
    _leaving = true;
    app.stopRest();
    await Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => SummaryScreen(view: next)));
  }

  Future<void> discard() async {
    final s = app.s;
    final view = this.view;
    if (view == null) return;
    final yes = await confirm(
      context,
      title: s.t('discardQ'),
      body: s.t('discardBody', {'n': doneCount(view)}),
      yes: s.t('discardWorkout'),
      no: s.t('keepTraining'),
    );
    if (!yes || !mounted) return;
    final next = await send((view) => [const ChangeDiscard()]);
    if (next == null || !mounted) return;
    _leaving = true;
    app.stopRest();
    final app_ = app;
    final command = next.undo;
    Navigator.of(context).pop();
    app_.say(
      s.t('discardedSnack'),
      action: command == null ? null : s.t('undo'),
      onAction: command == null
          ? null
          : () async {
              final back = await app_.attempt(
                () => app_.core.command(
                  workout: next.id,
                  id: newId(),
                  changes: [ChangeUndo(command: command)],
                ),
              );
              if (back != null) await app_.refreshHome();
            },
    );
  }

  Future<void> addExercise() async {
    final s = app.s;
    final exercise = await pickExercise(context, title: s.t('addExercise'));
    if (exercise == null) return;
    final entry = newId();
    final set = newId();
    final next = await send(
      (view) => [
        ChangeAddEntry(
          entry: entry,
          after: view.entries.isEmpty ? null : view.entries.last.id,
          exercise: exercise,
        ),
        ChangeAddSet(entry: entry, set: set, role: const RoleWork()),
      ],
    );
    if (next == null || !mounted) return;
    setState(() {
      picked = set;
      openEntry = entry;
    });
    app.say(s.t('exAdded', {'name': exercise.name}));
    _showCurrent();
  }

  Future<void> addSet(String entryId, {String? after}) async {
    final set = newId();
    final next = await send((view) {
      final entry = findEntry(view, entryId);
      if (entry == null) return null;
      final from = after == null
          ? entry.sets.lastOrNull
          : entry.sets.where((other) => other.id == after).firstOrNull;
      return [
        ChangeAddSet(
          entry: entryId,
          set: set,
          after: from?.id,
          role: from?.role ?? const RoleWork(),
          weight: from?.done?.weight ?? from?.aimWeight,
          reps: from?.done?.reps ?? from?.aimReps,
        ),
        if (entry.skipped) ChangeSkip(entry: entryId, skipped: false),
      ];
    });
    if (next != null && mounted) {
      setState(() {
        picked = set;
        openEntry = entryId;
      });
      _showCurrent();
    }
  }

  Future<void> note({String? entry, String? set}) async {
    final s = app.s;
    final view = this.view;
    if (view == null) return;
    final String now;
    final String title;
    if (set != null) {
      final found = findSet(view, set);
      if (found == null) return;
      now = found.set.note;
      title = s.t('setNote');
    } else if (entry != null) {
      final found = findEntry(view, entry);
      if (found == null) return;
      now = found.note;
      title = s.t('exNote');
    } else {
      now = view.note;
      title = s.t('workoutNote');
    }
    final text = await askNote(context, title: title, text: now);
    if (text == null || text == now) return;
    final next = await send(
      (view) => [
        if (set != null)
          ChangeNoteSet(set: set, text: text)
        else if (entry != null)
          ChangeNoteEntry(entry: entry, text: text)
        else
          ChangeNoteWorkout(text: text),
      ],
    );
    if (next != null) app.say(s.t('noteSaved'));
  }

  Future<void> swap(String entryId) async {
    final s = app.s;
    final view = this.view;
    final entry = view == null ? null : findEntry(view, entryId);
    if (entry == null) return;
    final done = entry.sets.where((set) => set.done != null).length;
    final info = [
      s.t('swapRule'),
      if (done > 0) s.n('swapSplit', done, {'name': entry.exercise.name}),
    ].join(' ');
    final exercise = await pickExercise(
      context,
      title: s.t('swapTitle', {'name': entry.exercise.name}),
      info: info,
      leaveOut: entry.exercise.id,
    );
    if (exercise == null) return;
    final rest = newId();
    final next = await send((view) => [ChangeSwap(entry: entryId, exercise: exercise, rest: rest)]);
    if (next == null || !mounted) return;
    final moved = findEntry(next, rest) ?? findEntry(next, entryId);
    final open = moved == null ? null : firstOpen(moved);
    setState(() {
      picked = open?.id;
      openEntry = moved?.id;
    });
    app.say(s.t('swapped', {'name': exercise.name}));
  }

  Future<void> skip(String entryId) async {
    final s = app.s;
    final view = this.view;
    final entry = view == null ? null : findEntry(view, entryId);
    if (entry == null) return;
    final skipped = !entry.skipped;
    final next = await send((view) => [ChangeSkip(entry: entryId, skipped: skipped)]);
    if (next == null || !mounted) return;
    if (!skipped) {
      final back = findEntry(next, entryId);
      final open = back == null ? null : firstOpen(back);
      setState(() {
        picked = open?.id ?? picked;
        openEntry = entryId;
      });
    } else if (findSet(next, picked)?.entry.id == entryId) {
      setState(() => picked = null);
    }
    app.say(s.t(skipped ? 'skipped' : 'unskipped', {'name': entry.exercise.name}));
  }

  Future<void> move(String entryId, int by) async {
    await send((view) {
      final entries = view.entries;
      final at = entries.indexWhere((entry) => entry.id == entryId);
      final to = at + by;
      if (at < 0 || to < 0 || to >= entries.length) return null;
      // After the entry that will be just before it.
      final String? after;
      if (by < 0) {
        after = to == 0 ? null : entries[to - 1].id;
      } else {
        after = entries[to].id;
      }
      return [ChangeMove(entry: entryId, after: after)];
    });
  }

  Future<void> clearSet(String setId) async {
    final next = await send((view) => [ChangeClear(set: setId)]);
    if (next != null && mounted) setState(() => picked = setId);
  }

  Future<void> removeSet(String setId) async {
    final next = await send((view) => [ChangeRemoveSet(set: setId)]);
    if (next == null || !mounted) return;
    if (picked == setId) setState(() => picked = null);
    app.say(app.s.t('setRemoved'));
  }

  // ---- Screen ----

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final view = this.view;
    if (view == null) {
      return Screen(
        title: s.t('workout'),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final now = current;
    final wide = MediaQuery.sizeOf(context).width >= 410;
    return Screen(
      title: workoutTitle(context, view.title),
      subtitle: Elapsed(startedAt: view.startedAt),
      actions: [
        if (wide)
          TextButton.icon(
            onPressed: view.undo == null ? null : undo,
            icon: const Icon(Icons.undo_rounded),
            label: Text(s.t('undo')),
            style: TextButton.styleFrom(foregroundColor: context.tokens.fgDim),
          )
        else
          IconButton(
            tooltip: s.t('undo'),
            onPressed: view.undo == null ? null : undo,
            icon: const Icon(Icons.undo_rounded),
          ),
        IconButton(
          tooltip: s.t('menu'),
          icon: const Icon(Icons.more_vert_rounded),
          onPressed: () => showWorkoutMenu(context, this),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: OutlinedButton(
            key: const Key('finish'),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.tokens.accent,
              side: BorderSide(color: context.tokens.accent.withValues(alpha: 0.55), width: 1.5),
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: finish,
            child: Text(s.t('finish')),
          ),
        ),
      ],
      body: SessionList(state: this, view: view, current: now),
      dock: Dock(state: this, view: view, current: now),
    );
  }
}
