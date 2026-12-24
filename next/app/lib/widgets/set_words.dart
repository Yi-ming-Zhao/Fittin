/// What the session screen works out from a [WorkoutView]: which set comes next, what a
/// set is called, how long to rest, what equipment to draw. No state: the view is the only
/// truth.
library;

import '../app/format.dart';
import '../app/strings.dart';
import '../bridge/core.dart';

enum SetKind { warm, top, back, work }

typedef Found = ({EntryView entry, SetView set});

// ---- Skipping one set ----

/// The set is left out today: not done, and not open any more.
bool isSkipped(SetView set) => set.done == null && set.skipped;

/// Neither done nor skipped.
bool isOpen(SetView set) => set.done == null && !isSkipped(set);

// ---- Finding ----

Found? findSet(WorkoutView view, String? id) {
  if (id == null) return null;
  for (final entry in view.entries) {
    for (final set in entry.sets) {
      if (set.id == id) return (entry: entry, set: set);
    }
  }
  return null;
}

EntryView? findEntry(WorkoutView view, String? id) =>
    id == null ? null : view.entries.where((entry) => entry.id == id).firstOrNull;

SetKind kindOf(EntryView entry, SetView set) {
  if (set.role is RoleWarmup) return SetKind.warm;
  if (set.backOff != null) return SetKind.back;
  final hasBackOffs = entry.sets.any((other) => other.backOff != null);
  return hasBackOffs ? SetKind.top : SetKind.work;
}

String kindWord(Strings s, SetKind kind) => s.t(switch (kind) {
  SetKind.warm => 'kWarm',
  SetKind.top => 'kTop',
  SetKind.back => 'kBack',
  SetKind.work => 'kWork',
});

/// The place of [set] as a lifter counts: work sets among the work sets, whatever their
/// kind, and warm-ups among the warm-ups. (2, 5) for "Set 2 of 5".
(int, int) placeOf(EntryView entry, SetView set) {
  final warm = set.role is RoleWarmup;
  final same = entry.sets.where((other) => (other.role is RoleWarmup) == warm).toList();
  return (same.indexWhere((other) => other.id == set.id) + 1, same.length);
}

/// "Set 2 of 5", "Warm-up 1 of 3".
String setLabel(Strings s, EntryView entry, SetView set) {
  final (i, n) = placeOf(entry, set);
  return s.t(set.role is RoleWarmup ? 'warmN' : 'setN', {'i': i, 'n': n});
}

SetView? firstOpen(EntryView entry) => entry.skipped ? null : entry.sets.where(isOpen).firstOrNull;

/// The entries of the superset of [entry] that are not skipped, in order.
List<EntryView> members(WorkoutView view, EntryView entry) {
  final label = entry.superset;
  if (label == null) return [entry];
  return view.entries.where((other) => other.superset == label && !other.skipped).toList();
}

/// A label like "A1" for an exercise of a superset.
String? groupLabel(WorkoutView view, EntryView entry) {
  final label = entry.superset;
  if (label == null || entry.skipped) return null;
  final group = members(view, entry);
  if (group.length < 2) return null;
  return '$label${group.indexWhere((other) => other.id == entry.id) + 1}';
}

/// The set to do after [set]: in a superset the partner's next set; otherwise the next open
/// set of the same exercise, then of the exercises after it.
SetView? nextAfter(WorkoutView view, String entryId, String setId) {
  final entries = view.entries;
  final at = entries.indexWhere((entry) => entry.id == entryId);
  if (at < 0) return firstOpenOf(view);
  final entry = entries[at];
  if (!entry.skipped && entry.superset != null) {
    final group = members(view, entry);
    final i = group.indexWhere((other) => other.id == entry.id);
    for (var k = 1; k <= group.length; k++) {
      final open = _firstOpenBut(group[(i + k) % group.length], setId);
      if (open != null) return open;
    }
  } else if (!entry.skipped) {
    final i = entry.sets.indexWhere((set) => set.id == setId);
    final after = entry.sets.skip(i + 1).where(isOpen).firstOrNull;
    final open = after ?? _firstOpenBut(entry, setId);
    if (open != null) return open;
  }
  for (var k = 1; k <= entries.length; k++) {
    final other = entries[(at + k) % entries.length];
    if (other.id == entry.id) continue;
    final open = _firstOpenBut(other, setId);
    if (open != null) return open;
  }
  return null;
}

SetView? _firstOpenBut(EntryView entry, String setId) =>
    entry.skipped ? null : entry.sets.where((set) => set.id != setId && isOpen(set)).firstOrNull;

SetView? firstOpenOf(WorkoutView view) {
  for (final entry in view.entries) {
    final open = firstOpen(entry);
    if (open != null) return open;
  }
  return null;
}

/// The sets of the exercises that are not skipped, in their order: what swiping left and
/// right goes through.
List<Found> orderedSets(WorkoutView view) => [
  for (final entry in view.entries)
    if (!entry.skipped)
      for (final set in entry.sets) (entry: entry, set: set),
];

/// The set before or after [setId] in [orderedSets], or null at the ends.
Found? neighbour(WorkoutView view, String setId, int by) {
  final all = orderedSets(view);
  final at = all.indexWhere((found) => found.set.id == setId);
  final to = at + by;
  if (at < 0 || to < 0 || to >= all.length) return null;
  return all[to];
}

/// Seconds of rest after [set] of [entry]. None when the partner of a superset is next:
/// the lifter goes straight on.
int restAfter(WorkoutView view, EntryView entry, SetView set) {
  if (entry.superset != null) {
    final group = members(view, entry);
    final i = group.indexWhere((other) => other.id == entry.id);
    if (group.skip(i + 1).any((other) => firstOpen(other) != null)) return 0;
  }
  final planned = entry.restSeconds;
  if (set.role is RoleWarmup) return planned == null ? 60 : (planned < 60 ? planned : 60);
  return planned ?? 120;
}

/// The program, or the lifter's past, expects a weight for this set.
bool needsWeight(EntryView entry, SetView set) {
  final target = set.planned?.target;
  if (target is TargetLoad || target is TargetMissing) return true;
  if (set.aimWeight != null || set.done?.weight != null) return true;
  return entry.lastTime.any((done) => done.weight != null);
}

/// The weight of the same set last time, for a set without a weight.
Weight? lastWeight(EntryView entry, SetView set) {
  final weights = entry.lastTime.map((done) => done.weight).whereType<Weight>().toList();
  if (weights.isEmpty) return null;
  final work = entry.sets.where((other) => other.role is RoleWork).toList();
  final i = work.indexWhere((other) => other.id == set.id);
  return i >= 0 && i < weights.length ? weights[i] : weights.last;
}

/// What this set did last time: the work set at the same place, or the last one.
DoneSet? lastDone(EntryView entry, SetView set) {
  final last = entry.lastTime;
  if (last.isEmpty || set.role is RoleWarmup) return null;
  final work = entry.sets.where((other) => other.role is RoleWork).toList();
  final i = work.indexWhere((other) => other.id == set.id);
  return i >= 0 && i < last.length ? last[i] : last.last;
}

/// The sets after [set] with the same plan whose aim is not [weight] yet.
List<SetView> sameAfter(WorkoutView view, SetView set, Weight weight) {
  final ids = set.sameAfter.toSet();
  return [
    for (final entry in view.entries)
      for (final other in entry.sets)
        if (ids.contains(other.id) &&
            isOpen(other) &&
            (other.aimWeight == null || !sameWeight(other.aimWeight!, weight)))
          other,
  ];
}

/// The set done last, as far as the order tells: the one before [current].
Found? doneBefore(WorkoutView view, String? current) {
  final all = orderedSets(view);
  final at = all.indexWhere((found) => found.set.id == current);
  return all.take(at < 0 ? all.length : at).where((found) => found.set.done != null).lastOrNull;
}

/// The work sets of [entry]: how many are done, of how many. "0 / 3" everywhere.
(int, int) workOf(EntryView entry) {
  final work = entry.sets.where((set) => set.role is! RoleWarmup);
  return (work.where((set) => set.done != null).length, work.length);
}

/// The work sets done in the whole workout, as its totals count them.
int workDone(WorkoutView view) => view.entries.fold(0, (sum, entry) => sum + workOf(entry).$1);

/// Every set done, warm-ups too.
int doneCount(WorkoutView view) =>
    view.entries.fold(0, (sum, entry) => sum + entry.sets.where((set) => set.done != null).length);

/// Sets neither done nor skipped, of exercises that are not skipped.
int openCount(WorkoutView view) => view.entries.fold(
  0,
  (sum, entry) => sum + (entry.skipped ? 0 : entry.sets.where(isOpen).length),
);

/// Work sets of [entry] that are not done. Warm-ups never count for the program, nor in the
/// core's totals.
int notDoneOf(EntryView entry) {
  final (done, all) = workOf(entry);
  return all - done;
}

/// Sets that will count as not done at the finish: open, skipped, or of a skipped exercise.
int notDoneCount(WorkoutView view) => view.entries.fold(0, (sum, entry) => sum + notDoneOf(entry));

/// An id for an exercise the lifter types: the same name gives the same id, so "last
/// time" finds it again.
String ownExerciseId(String name) {
  final slug = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
  return 'own:$slug';
}

// ---- What to draw ----

enum Equipment { barbell, plates, dumbbell, bodyweight, machine }

/// What the set is done with, for the drawing on the card. Plates come from the core. The
/// rest is guessed from the exercise's id the way the core's `place.rs` guesses it, HERE
/// ONLY, until the core sends the kind of an exercise with the per-hand flag.
Equipment equipmentOf(EntryView entry, SetView set) {
  final plates = set.plates;
  if (plates != null) return plates.bothSides ? Equipment.barbell : Equipment.plates;
  final id = entry.exercise.id.toLowerCase();
  bool has(List<String> words) => words.any(id.contains);
  if (has(['dumbbell', 'db_', 'split_squat'])) return Equipment.dumbbell;
  if (has([
    'pull_up',
    'pullup',
    'pull-up',
    'chin',
    'dip',
    'plank',
    'push_up',
    'pushup',
    'push-up',
  ])) {
    return Equipment.bodyweight;
  }
  return Equipment.machine;
}

/// The weight the card shows: what was done, else the aim.
Weight? shownWeight(SetView set) => set.done != null ? set.done!.weight : set.aimWeight;

/// The reps the card shows: what was done, else the aim.
int? shownReps(SetView set) => set.done?.reps ?? set.aimReps;

/// The plates of the weight shown, when they are the core's for that weight.
Plates? shownPlates(SetView set) {
  final weight = shownWeight(set);
  final aim = set.aimWeight;
  if (weight == null || aim == null || !sameWeight(weight, aim)) return null;
  return set.plates;
}

/// "100 × 5 @8": a done set in few characters, for the rail and "last time".
String shortDone(DoneSet done, {bool timed = false}) {
  final rpe = done.rpe == null ? '' : ' @${number(done.rpe!)}';
  final weight = done.weight;
  if (timed) return '${done.reps} s${weight == null ? '' : ' × ${number(weight.value)}'}$rpe';
  if (weight == null) return '× ${done.reps}$rpe';
  return '${number(weight.value)} × ${done.reps}$rpe';
}

/// "102.5 × 5", "BW × 8–12", "— × 5": the aim in few characters.
String shortAim(Strings s, SetView set, {required String bodyweight}) {
  final reps =
      set.aimReps?.toString() ?? (set.planned == null ? '–' : repsText(s, set.planned!.reps));
  final weight = set.aimWeight;
  if (isTimed(set)) return weight == null ? reps : '${number(weight.value)} × $reps';
  return '${weight == null ? bodyweight : number(weight.value)} × $reps';
}
