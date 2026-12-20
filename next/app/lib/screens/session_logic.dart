/// What the session screen works out from a [WorkoutView]: which set comes next, what a
/// set is called, how long to rest. No state: the view is the only truth.
library;

import '../app/format.dart';
import '../app/strings.dart';
import '../bridge/core.dart';

enum SetKind { warm, top, back, work }

typedef Found = ({EntryView entry, SetView set});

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

/// "Top set", "Set 2 of 5", "Warm-up 1 of 3".
String setLabel(Strings s, EntryView entry, SetView set) {
  final kind = kindOf(entry, set);
  final same = entry.sets.where((other) => kindOf(entry, other) == kind).toList();
  final i = same.indexWhere((other) => other.id == set.id) + 1;
  final n = same.length;
  final values = {'i': i, 'n': n};
  return switch (kind) {
    SetKind.top => n > 1 ? s.t('topN', values) : s.t('topSet'),
    SetKind.warm => s.t('warmN', values),
    SetKind.back => s.t('backN', values),
    SetKind.work => s.t('setN', values),
  };
}

SetView? firstOpen(EntryView entry) =>
    entry.skipped ? null : entry.sets.where((set) => set.done == null).firstOrNull;

/// The entries of the superset of [entry] that are not skipped, in order.
List<EntryView> members(WorkoutView view, EntryView entry) {
  final label = entry.superset;
  if (label == null) return [entry];
  return view.entries.where((other) => other.superset == label && !other.skipped).toList();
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
      final open = firstOpen(group[(i + k) % group.length]);
      if (open != null) return open;
    }
  } else if (!entry.skipped) {
    final i = entry.sets.indexWhere((set) => set.id == setId);
    final after = entry.sets.skip(i + 1).where((set) => set.done == null).firstOrNull;
    final open = after ?? firstOpen(entry);
    if (open != null) return open;
  }
  for (var k = 1; k <= entries.length; k++) {
    final other = entries[(at + k) % entries.length];
    if (other.id == entry.id) continue;
    final open = firstOpen(other);
    if (open != null) return open;
  }
  return null;
}

SetView? firstOpenOf(WorkoutView view) {
  for (final entry in view.entries) {
    final open = firstOpen(entry);
    if (open != null) return open;
  }
  return null;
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

/// The sets after [set] with the same plan whose aim is not [weight] yet.
List<SetView> sameAfter(WorkoutView view, SetView set, Weight weight) {
  final ids = set.sameAfter.toSet();
  return [
    for (final entry in view.entries)
      for (final other in entry.sets)
        if (ids.contains(other.id) &&
            other.done == null &&
            (other.aimWeight == null || !sameWeight(other.aimWeight!, weight)))
          other,
  ];
}

int doneCount(WorkoutView view) =>
    view.entries.fold(0, (sum, entry) => sum + entry.sets.where((set) => set.done != null).length);

int openCount(WorkoutView view) =>
    view.entries.fold(0, (sum, entry) => sum + entry.sets.where((set) => set.done == null).length);

/// An id for an exercise the lifter types: the same name gives the same id, so "last
/// time" finds it again.
String ownExerciseId(String name) {
  final slug = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
  return 'own:$slug';
}
