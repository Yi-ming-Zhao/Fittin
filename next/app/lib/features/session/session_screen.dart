/// A workout being trained (DESIGN.md §4.3): the top bar, the exercise header with its
/// rail, the set card stack (or the classic list), and the dock with what to do now. Every
/// tap that changes the workout is one command; the core answers with the whole workout,
/// which is what is drawn. The card animates while the core answers, so nothing ever waits
/// on screen.
library;

import 'dart:async';

import 'package:flutter/services.dart';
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
import '../me/converter_sheet.dart';
import '../summary/summary_screen.dart';
import 'card_stack.dart';
import 'classic.dart';
import 'exercise_header.dart';
import 'exercise_picker.dart';
import 'set_dock.dart';
import 'session_sheets.dart';
import 'side.dart';
import 'top_bar.dart';
import 'why_sheet.dart';

/// How the sets are logged: one card at a time, or the classic list (1.6 "traditional").
enum LogMode { card, classic }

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
  bool failed = false;

  /// The set the lifter went to. Without one, the first open set is current.
  String? picked;

  /// The exercise shown, when it has no set to show (empty, skipped, or done).
  String? openEntry;
  Offer? offer;

  /// RPE chosen for a set that is not done yet: it goes with the set when it is done.
  final rpe = <String, double?>{};

  /// The done set whose RPE was chosen last: it can be changed for the rest of the rest.
  String? rated;

  /// Reps typed for a set that had none, kept until the set is logged.
  final _typed = <String, int>{};

  final stackKey = GlobalKey<SetCardStackState>();

  /// One command at a time, each built from the newest workout.
  Future<void> _queue = Future.value();
  bool _leaving = false;

  /// Kept, because [dispose] cannot look it up.
  late final AppState app;

  @override
  void initState() {
    super.initState();
    app = context.appRead;
    view = widget.initial;
    if (view == null) _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      app.device.keepAwake(app.keepsAwake);
      app.toasts.atTop = true;
      if (view case final view?) _showRest(view);
    });
  }

  @override
  void dispose() {
    app.device.keepAwake(false);
    app.toasts.atTop = false;
    super.dispose();
  }

  Future<void> _load() async {
    if (failed) setState(() => failed = false);
    final loaded = await app.attempt(() => app.core.workout(widget.workoutId));
    if (!mounted) return;
    setState(() {
      view = loaded ?? view;
      failed = loaded == null && view == null;
    });
    if (loaded != null) _showRest(loaded);
  }

  /// With the next set, for the lock screen: "Next: 100 kg × 5", with its exercise when it is
  /// another one.
  void _showRest(WorkoutView view) {
    final rest = view.rest;
    final set = rest == null ? null : nextAfter(view, rest.entry, rest.set);
    final next = set == null ? null : findSet(view, set.id);
    String? text;
    if (next != null) {
      final weight = weightOf(next.set);
      final reps =
          shownReps(next.set)?.toString() ??
          switch (next.set.planned?.reps) {
            null => null,
            final planned => repsText(app.s, planned),
          };
      final what = [if (weight != null) weightText(weight), ?reps].join(' × ');
      text = app.s.ss('restNext', {
        'what': [
          if (next.entry.id != rest?.entry || what.isEmpty) next.entry.exercise.name,
          if (what.isNotEmpty) what,
        ].join(' · '),
      });
    }
    app.showRest(view.id, rest, next: text);
  }

  LogMode get mode => app.logsInList ? LogMode.classic : LogMode.card;

  void setMode(LogMode mode) =>
      app.setLogging(mode == LogMode.classic ? const LoggingModeList() : const LoggingModeCards());

  /// The first three workouts show how to swipe.
  bool get showHint => (app.home?.recent.length ?? 0) < 3;

  // ---- What is current ----

  Found? get current {
    final view = this.view;
    if (view == null) return null;
    final found = findSet(view, picked);
    if (found != null && !found.entry.skipped) return found;
    final entry = findEntry(view, openEntry);
    if (entry != null) {
      if (entry.skipped || entry.sets.isEmpty) return null;
      final open = firstOpen(entry);
      if (open != null) return (entry: entry, set: open);
    }
    final open = firstOpenOf(view);
    return open == null ? null : findSet(view, open.id);
  }

  /// The exercise on screen: the current set's, or the one gone to.
  EntryView? get shownEntry {
    final view = this.view;
    if (view == null) return null;
    final now = current;
    if (now != null) return now.entry;
    return findEntry(view, openEntry) ?? view.entries.lastOrNull;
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

  /// Goes to [entryId]: its first open set, else its last set, else the exercise alone.
  void openExercise(String entryId) {
    final view = this.view;
    final entry = view == null ? null : findEntry(view, entryId);
    if (entry == null) return;
    final open = firstOpen(entry);
    setState(() {
      openEntry = entry.id;
      offer = null;
      picked = entry.skipped ? null : (open ?? entry.sets.lastOrNull)?.id;
    });
  }

  /// The set after (1) or before (−1) the current one, as swiping left or right goes.
  Found? neighbourOf(int by) {
    final view = this.view, now = current;
    if (view == null || now == null) return null;
    return neighbour(view, now.set.id, by);
  }

  void go(int by) {
    final to = neighbourOf(by);
    if (to == null) return;
    HapticFeedback.selectionClick();
    pick(to.set.id);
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
    if (next != null) {
      if (mounted) setState(() => view = next);
      _showRest(next);
    }
    return next;
  }

  // ---- The weight and the reps ----

  /// The weight the card shows for [set]: done or aimed.
  Weight? weightOf(SetView set) => shownWeight(set);

  /// The reps the card shows for [set]: done, aimed, or typed before it is logged.
  int? repsOf(SetView set) => shownReps(set) ?? _typed[set.id];

  Future<void> stepWeight(String setId, Pick pick) async {
    final next = await send((view) async {
      final found = findSet(view, setId);
      if (found == null) return null;
      final set = found.set;
      // From bodyweight, "+" goes to the lightest load that can be added.
      final now =
          weightOf(set) ??
          (needsWeight(found.entry, set) ? null : Weight(value: 0, unit: app.unit));
      if (now == null) return null;
      final loaded = await app.attempt(
        () => app.core.load(exercise: found.entry.exercise.id, wanted: now, pick: pick),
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
    final weight = await askWeight(found, message: null);
    if (weight != null) await _setWeight(setId, weight);
  }

  /// The set done before this one in its exercise, when the card holds another weight and
  /// repeating it in one tap helps: this set has no weight yet, or the lifter left the plan.
  /// A program that goes up from set to set would offer it before every set.
  DoneSet? repeatable(Found found) {
    final set = found.set;
    if (!isOpen(set) || set.role is RoleWarmup || isTimed(set)) return null;
    final before = found.entry.sets
        .takeWhile((other) => other.id != set.id)
        .where((other) => other.done != null && other.role is RoleWork)
        .lastOrNull;
    final weight = before?.done?.weight;
    if (weight == null) return null;
    final now = weightOf(set);
    if (now == null) return before!.done;
    final planned = targetWeight(before!.planned?.target);
    final leftPlan = planned != null && !sameWeight(planned, weight);
    return leftPlan && !sameWeight(now, weight) ? before.done : null;
  }

  /// As many as possible is not a number to repeat.
  bool repeatsReps(SetView set) => set.planned?.reps is! RepsAmrap;

  Future<void> repeatLast(String setId) async {
    final next = await send((view) {
      final found = findSet(view, setId);
      final last = found == null ? null : repeatable(found);
      if (last == null) return null;
      final reps = repeatsReps(found!.set) ? last.reps : found.set.aimReps;
      return [ChangeAim(set: setId, weight: last.weight, reps: reps)];
    });
    if (next != null) _afterAim(next, setId);
  }

  Future<void> _setWeight(String setId, Weight weight) async {
    final next = await send((view) {
      final found = findSet(view, setId);
      return found == null ? null : _weightChanges(found.set, weight);
    });
    if (next != null) _afterAim(next, setId);
  }

  /// The weight of the current set in the other unit and on a bar of that unit, which the
  /// set can take over: a program in kilograms in a gym with pounds.
  Future<void> convert() async {
    final now = current;
    final open = now != null && now.set.done == null;
    final barbell = open && equipmentOf(now.entry, now.set) == Equipment.barbell;
    final weight = await showConverter(
      context,
      from: now == null ? null : weightOf(now.set),
      forSet: barbell,
    );
    if (weight != null && now != null) await _setWeight(now.set.id, weight);
  }

  List<Change>? _weightChanges(SetView set, Weight typed) {
    final done = set.done;
    // Never "0 kg": nothing on the bar or the belt is no weight.
    final weight = typed.value <= 0 ? null : typed;
    bool same(Weight? now) =>
        now == null || weight == null ? now == weight : sameWeight(now, weight);
    if (done != null) {
      if (same(done.weight)) return null;
      return [
        ChangeRecord(
          set: set.id,
          done: DoneSet(weight: weight, reps: done.reps, rpe: done.rpe),
        ),
      ];
    }
    if (same(set.aimWeight)) return null;
    return [ChangeAim(set: set.id, weight: weight, reps: set.aimReps ?? _typed[set.id])];
  }

  /// After the weight of a set changed: offer the same for the remaining sets like it.
  void _afterAim(WorkoutView view, String setId) {
    final found = findSet(view, setId);
    final weight = found?.set.aimWeight;
    if (found == null || found.set.done != null || weight == null || !mounted) return;
    if (found.set.role is RoleWarmup) return;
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
      final now = repsOf(set);
      final int value;
      if (now == null) {
        final least =
            minReps(set.planned?.reps) ??
            (set.planned?.reps is RepsSeconds ? (set.planned!.reps as RepsSeconds).seconds : null);
        value = least == null ? (by > 0 ? 1 : 0) : (by > 0 ? least : least - 1);
      } else {
        value = now + step;
      }
      return _repsChanges(set, value.clamp(0, isTimed(set) ? 3600 : 99));
    });
  }

  Future<void> typeReps(String setId) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    final reps = await askReps(found, message: null);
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

  /// [value] null clears it.
  Future<void> chooseRpe(String setId, double? value) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    if (found.set.done == null) {
      setState(() => rpe[setId] = value);
      return;
    }
    await send((view) {
      final found = findSet(view, setId);
      final done = found?.set.done;
      if (done == null || done.rpe == value) return null;
      rated = setId;
      return [
        ChangeRecord(
          set: setId,
          done: DoneSet(weight: done.weight, reps: done.reps, rpe: value),
        ),
      ];
    });
  }

  /// The RPE of [set] as it shows: what was done, or what was chosen for it.
  double? rpeOf(SetView set) => set.done != null ? set.done!.rpe : rpe[set.id];

  /// The planned RPE of [set] waits until the lifter said how hard it was.
  bool hidesTarget(SetView set) => app.ratesFirst && set.planned?.rpe != null && rpeOf(set) == null;

  /// The whole RPE scale, in a sheet.
  Future<void> pickRpe(String setId) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    final chosen = await showRpePicker(context, value: rpeOf(found.set));
    if (chosen == null || !mounted) return;
    await chooseRpe(setId, chosen.value);
  }

  // ---- Logging, skipping ----

  /// [found] can be logged as it shows: no number it needs is missing.
  bool readyToLog(Found found) =>
      found.set.done != null || !missesWeight(found) && repsOf(found.set) != null;

  bool missesWeight(Found found) =>
      weightOf(found.set) == null && needsWeight(found.entry, found.set);

  /// The current set is logged as it shows, or a number it misses is asked for. A set that
  /// is done goes on to the next one.
  void log() {
    final now = current;
    if (now == null) return;
    final stack = stackKey.currentState;
    if (mode == LogMode.card && stack != null) return stack.commit(SwipeDirection.up);
    if (!readyToLog(now)) return unawaited(askThenLog(now));
    HapticFeedback.lightImpact();
    unawaited(logCurrent());
  }

  void skip() {
    final stack = stackKey.currentState;
    if (mode == LogMode.card && stack != null) return stack.commit(SwipeDirection.down);
    HapticFeedback.selectionClick();
    unawaited(skipSet());
  }

  bool _asking = false;

  /// For a set that misses a number; nothing is made up. A weight is chosen before the
  /// set, so it is only filled in. The reps are known after it, so with them the set is
  /// logged, the card flying up as usual.
  Future<void> askThenLog(Found found) async {
    if (_asking) return;
    _asking = true;
    try {
      app.device.unlockSound();
      final set = found.set;
      if (missesWeight(found)) return await typeWeight(set.id);
      final reps = await askReps(found, message: _repsMessage(set), log: true);
      if (reps == null || !mounted) return;
      setState(() => _typed[set.id] = reps);
      log();
    } finally {
      _asking = false;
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

  /// Records the current set as it shows and goes on to the next one at once; the rest
  /// starts when the core has it. A set already done goes on to the next open one.
  Future<void> logCurrent() async {
    final now = current;
    final view = this.view;
    if (now == null || view == null) return;
    app.device.unlockSound();
    final following = nextAfter(view, now.entry.id, now.set.id);
    if (now.set.done != null) {
      final to = following?.id ?? neighbour(view, now.set.id, 1)?.set.id;
      if (to != null) pick(to);
      return;
    }
    final set = now.set;
    final weight = weightOf(set);
    final reps = repsOf(set);
    if (reps == null) return;
    final chosen = rpe[set.id];
    // The next set is current at once; the core's answer only confirms it.
    _goTo(view, following, now.entry.id);
    final next = await send((view) {
      final found = findSet(view, set.id);
      if (found == null || found.set.done != null) return null;
      return [
        ChangeRecord(
          set: set.id,
          done: DoneSet(weight: weight, reps: reps, rpe: chosen),
        ),
      ];
    });
    if (next == null || !mounted) return;
    final found = findSet(next, set.id);
    if (found == null) return;
    final after = nextAfter(next, found.entry.id, set.id);
    final planned = found.set.planned?.drops ?? const <DropSet>[];
    if (planned.isNotEmpty) {
      app.say(
        app.s.ss('dropsAsk', {'what': dropsText(planned)}),
        action: app.s.ss('dropsAskDid'),
        onAction: () => _saveDrops(set.id, planned),
        seconds: 12,
      );
    }
    setState(() {
      rpe.remove(set.id);
      _typed.remove(set.id);
      if (picked == following?.id) {
        picked = after?.id;
        openEntry = after == null ? found.entry.id : findSet(next, after.id)?.entry.id;
      }
    });
  }

  void _goTo(WorkoutView view, SetView? set, String fallbackEntry) {
    setState(() {
      picked = set?.id;
      openEntry = set == null ? fallbackEntry : findSet(view, set.id)?.entry.id;
      offer = null;
    });
  }

  /// Skip: the current set is left out today (it counts as not done, as a set still
  /// open at the finish) and the next open set is current at once.
  Future<void> skipSet() async {
    final now = current;
    final view = this.view;
    if (now == null || view == null || !isOpen(now.set)) return;
    final following = nextAfter(view, now.entry.id, now.set.id);
    _goTo(view, following, now.entry.id);
    final next = await send((view) => [ChangeSkipSet(set: now.set.id, skipped: true)]);
    if (next != null) rpe.remove(now.set.id);
  }

  /// A skipped set is open again.
  Future<void> unskipSet(String setId) async {
    final next = await send((view) => [ChangeSkipSet(set: setId, skipped: false)]);
    if (next != null && mounted) pick(setId);
  }

  /// A set the lifter added is a warm-up, or a work set after all.
  Future<void> setRole(String setId, Role role) =>
      send((view) => [ChangeRole(set: setId, role: role)]);

  String _lineOf(Found found) =>
      '${found.entry.exercise.name} · ${setLabel(app.s, found.entry, found.set)}';

  /// What followed a set without a rest.
  Future<void> drops(String setId) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    final drops = await showDrops(context, line: _lineOf(found), set: found.set);
    if (drops != null && mounted) await _saveDrops(setId, drops);
  }

  Future<void> _saveDrops(String setId, List<DropSet> drops) => send((view) {
    final now = findSet(view, setId)?.set.drops;
    return now == null || listEquals(now, drops) ? null : [ChangeDrops(set: setId, done: drops)];
  });

  /// What the lifter saw in a set.
  Future<void> observe(String setId) async {
    final view = this.view;
    final found = view == null ? null : findSet(view, setId);
    if (found == null) return;
    final seen = await showObserved(context, line: _lineOf(found), now: found.set.observed);
    if (seen == null || !mounted || seen == found.set.observed) return;
    await send((view) => [ChangeObserve(set: setId, observed: seen)]);
  }

  Future<void> removeSets(List<String> sets) =>
      send((view) => [for (final set in sets) ChangeRemoveSet(set: set)]);

  // ---- Asking for numbers ----

  Future<Weight?> askWeight(Found found, {required String? message}) async {
    final s = app.s;
    final set = found.set;
    final shown = weightOf(set);
    var unit = shown?.unit ?? app.unit;
    final kg = unit is WeightUnitKg;
    final quick = <QuickValue>[];
    final last = lastWeight(found.entry, set);
    if (last != null && last.unit == unit) {
      quick.add((s.ss('quickLast', {'w': number(last.value)}), last.value));
    }
    final aim = set.aimWeight ?? targetWeight(set.planned?.target);
    if (aim != null && aim.unit == unit && (last == null || !sameWeight(last, aim))) {
      quick.add((s.ss('quickAim', {'w': number(aim.value)}), aim.value));
    }
    if (shown != null) {
      final step = kg ? 2.5 : 5.0;
      if (shown.value - step >= 0) quick.add(('−${number(step)}', shown.value - step));
      quick.add(('+${number(step)}', shown.value + step));
    }
    final result = await showWeightPad(
      context,
      title: s.t('padWeight'),
      eyebrow: '${found.entry.exercise.name} · ${setLabel(s, found.entry, set)}',
      message: message,
      value: shown?.value,
      unit: unitText(unit),
      quick: quick,
      check: (typed) => app.attempt<UnusualWeight?>(
        () => app.core.checkWeight(workout: widget.workoutId, set: set.id, typed: typed),
      ),
    );
    if (result == null || result.value < 0) return null;
    unit = result.unit == 'lb' ? const WeightUnitLbs() : const WeightUnitKg();
    return Weight(value: result.value, unit: unit);
  }

  /// With [log] the set is logged with them, and the button says so.
  Future<int?> askReps(Found found, {required String? message, bool log = false}) async {
    final s = app.s;
    final set = found.set;
    final timed = isTimed(set);
    final reps = set.planned?.reps;
    final quick = <QuickValue>[
      if (reps is RepsAmrap)
        for (var n = reps.min; n <= reps.min + 4; n++) ('$n', n.toDouble()),
      if (reps is RepsRange)
        for (var n = reps.min; n <= reps.max && n <= reps.min + 6; n++) ('$n', n.toDouble()),
    ];
    final value = await showRepsPad(
      context,
      title: s.t(timed ? 'padTime' : 'padReps'),
      eyebrow: '${found.entry.exercise.name} · ${setLabel(s, found.entry, set)}',
      message: message,
      value: repsOf(set)?.toDouble(),
      unit: timed ? s.ss('secsUnit') : s.t('repsUnit'),
      quick: quick,
      doneLabel: log ? s.ss('logSetShort') : null,
    );
    if (value == null || value < 0) return null;
    return value.round();
  }

  // ---- Sheets ----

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

  void showLastTimeOf(String entryId) {
    final view = this.view;
    final entry = view == null ? null : findEntry(view, entryId);
    if (entry == null) return;
    showLastTime(context, entry: entry);
  }

  // ---- The workout ----

  /// How long the rest of an exercise is meant to be: in this workout, and with [always]
  /// in every workout from now on.
  Future<void> setRest(String entryId, {required int? seconds, required bool always}) async {
    final view = this.view;
    final entry = view == null ? null : findEntry(view, entryId);
    if (entry == null) return;
    final own = always ? seconds : null;
    if (own != entry.ownRest) {
      final id = entry.exercise.id;
      final saved = await app.attempt(
        () => app.core.setRest(id, own),
        retry: again(() => setRest(entryId, seconds: seconds, always: always)),
      );
      if (saved == null || !mounted) return;
    }
    if (seconds != entry.restSeconds) {
      await send((view) => [ChangeRest(entry: entryId, seconds: seconds)]);
    } else {
      await _load();
    }
  }

  /// [entryId] goes to the place [to] among the exercises, from 0.
  Future<void> moveTo(String entryId, int to) async {
    await send((view) {
      final others = view.entries.where((entry) => entry.id != entryId).toList();
      if (others.length == view.entries.length || view.entries[to].id == entryId) return null;
      return [ChangeMove(entry: entryId, after: to == 0 ? null : others[to - 1].id)];
    });
  }

  Future<void> undo() async {
    final s = app.s;
    final before = view;
    final next = await send((view) {
      final undo = view.undo;
      return undo == null ? null : [ChangeUndo(command: undo)];
    });
    if (next == null) {
      app.say(s.t('nothingToUndo'));
      return;
    }
    // A set that is open again (it was done or skipped) is where the lifter goes on.
    final undone = before?.entries.expand((entry) => entry.sets).where((set) => !isOpen(set)).where(
      (set) {
        final now = findSet(next, set.id)?.set;
        return now != null && isOpen(now);
      },
    ).firstOrNull;
    setState(() {
      offer = null;
      if (undone != null && findSet(next, undone.id) != null) {
        picked = undone.id;
        openEntry = findSet(next, undone.id)!.entry.id;
      } else if (findSet(next, picked) == null) {
        picked = null;
      }
    });
    stackKey.currentState?.rise(fromAbove: true);
    app.say(s.t('undone'));
  }

  Future<void> finish() async {
    final view = this.view;
    if (_leaving || view == null) return;
    final yes = await confirmFinish(context, view: view);
    if (!yes || !mounted) return;
    final next = await send((view) => [const ChangeFinish()]);
    if (next == null || !mounted || next.status is! StatusFinished) return;
    _leaving = true;
    await Navigator.of(context)
        .pushReplacement(summaryRoute(context, SummaryScreen(workoutId: next.id, initial: next)));
  }

  Future<void> discard() async {
    final s = app.s;
    final view = this.view;
    if (view == null) return;
    final yes = await confirmDiscard(context, done: doneCount(view));
    if (!yes || !mounted) return;
    final next = await send((view) => [const ChangeDiscard()]);
    if (next == null || !mounted) return;
    _leaving = true;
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

  /// How the lifter sets up for an exercise, for every workout in this gym.
  Future<void> setup(String entryId) async {
    final view = this.view;
    final entry = view == null ? null : findEntry(view, entryId);
    if (entry == null) return;
    final text = await askSetup(context, name: entry.exercise.name, text: entry.setup);
    if (text == null || text == entry.setup) return;
    await _saveSetup(view!.id, entryId, text);
  }

  /// In turn with the commands, so an answer never shows an older workout.
  Future<void> _saveSetup(String workout, String entry, String text) =>
      _queue = _queue.then((_) async {
        final next = await app.attempt(
          () => app.core.saveSetup(workout: workout, entry: entry, text: text),
          retry: again(() => unawaited(_saveSetup(workout, entry, text))),
        );
        if (next != null && mounted) setState(() => view = next);
      });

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
      insteadOf: entry.exercise.id,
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

  Future<void> skipExercise(String entryId) async {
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
    } else if (findSet(next, picked)?.entry.id == entryId || openEntry == entryId) {
      setState(() {
        picked = null;
        openEntry = null;
      });
    }
    app.say(s.t(skipped ? 'skipped' : 'unskipped', {'name': entry.exercise.name}));
  }

  Future<void> move(String entryId, int by) async {
    final entries = view?.entries ?? const [];
    final to = entries.indexWhere((entry) => entry.id == entryId) + by;
    if (to >= 0 && to < entries.length) await moveTo(entryId, to);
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
    final width = MediaQuery.sizeOf(context).width;
    final side = Space.side(width);
    final Widget body;
    if (view == null) {
      body = failed
          ? Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: side),
                child: ErrorState(
                  title: s.ss('loadFailedTitle'),
                  body: s.ss('loadFailedBody'),
                  onRetry: _load,
                ),
              ),
            )
          : SessionSkeleton(side: side);
    } else {
      final now = current;
      final entry = shownEntry;
      body = Column(
        children: [
          if (entry != null)
            Padding(
              padding: EdgeInsets.fromLTRB(side, 0, side, 0),
              child: ExerciseHeader(state: this, view: view, entry: entry, current: now),
            ),
          Expanded(
            child: mode == LogMode.classic && entry != null
                ? ClassicList(state: this, view: view, entry: entry, current: now)
                : Padding(
                    padding: EdgeInsets.fromLTRB(side, Space.x2, side, 0),
                    child: SetCardStack(key: stackKey, state: this, view: view, current: now),
                  ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(side, Space.x3, side, Space.x3),
            child: SetDock(state: this, view: view, current: now),
          ),
        ],
      );
    }
    final wide = TwoColumns.of(context) && view != null;
    final column = TwoColumns.column(context);
    return Material(
      type: MaterialType.transparency,
      child: FittinCanvas(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (wide ? TwoColumns.widest : Space.column) + 2 * side,
              ),
              child: Column(
                children: [
                  SessionTopBar(state: this, view: view),
                  Expanded(
                    // The set keeps its margins on both sides; they are part of the gap.
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (wide)
                          SizedBox(width: column + 2 * side, child: body)
                        else
                          Expanded(child: body),
                        if (wide) ...[
                          const SizedBox(width: TwoColumns.gap - Space.x5),
                          SizedBox(
                            width: column,
                            child: SessionSide(state: this, view: view, entry: shownEntry),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The route into the summary: a gentle rise (DESIGN.md §4.4).
Route<void> summaryRoute(BuildContext context, Widget screen) => PageRouteBuilder<void>(
  transitionDuration: Motion.of(context, Motion.route),
  reverseTransitionDuration: Motion.of(context, Motion.card),
  pageBuilder: (_, _, _) => screen,
  transitionsBuilder: (context, animation, _, child) {
    final curved = CurvedAnimation(parent: animation, curve: Motion.enter);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  },
);

/// What the session shows while the workout loads: the shapes of the header and the card.
class SessionSkeleton extends StatelessWidget {
  const SessionSkeleton({super.key, required this.side});

  final double side;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3 + 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(width: 150, height: 10),
          const SizedBox(height: Space.x3),
          const Skeleton(width: 220, height: 24),
          const SizedBox(height: Space.x5),
          const Skeleton(height: 6, radius: 3),
          const SizedBox(height: Space.x5),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.setCard),
                border: Border.all(color: t.borderSubtle, width: hairline(context)),
              ),
              padding: const EdgeInsets.all(Space.card),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 96, height: 24, radius: 12),
                  Spacer(),
                  Center(child: Skeleton(width: 200, height: 56, radius: 10)),
                  SizedBox(height: Space.x6),
                  Center(child: Skeleton(width: 120, height: 32, radius: 10)),
                  Spacer(),
                  Skeleton(height: 64, radius: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
