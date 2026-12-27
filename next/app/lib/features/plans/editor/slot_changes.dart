/// Changes to the sets of an exercise, and what they need around them: a percentage needs
/// a max to be of, a working weight needs something that remembers it.
library;

import '../../../app/ids.dart';
import '../../../bridge/core.dart';
import 'plan_draft.dart';

/// The kind of max the plan asks for first, so that a new one is of the same kind.
MaxKind usualKind(PlanDraft draft) =>
    draft.base.lifts.map((lift) => lift.max).whereType<LiftMaxFormOwn>().firstOrNull?.kind ??
    const MaxKindOneRepMax();

/// The sets [groups] at [at], with a max or a working weight when they are the first to
/// need one.
PlanDraft withSets(PlanDraft draft, SlotAt at, List<GroupForm> groups, {int stage = 0}) {
  var now = draft.withGroups(at, groups, stage: stage);
  final slot = now.slot(at)!;
  if (slot.lift == null && groups.any((group) => group.load is LoadFormOfMax)) {
    now = withOwnLift(now, at);
  }
  if (slot.track == null && groups.any((group) => group.load is LoadFormOfWorking)) {
    final track = newTrack(slot);
    now = now.withTrack(track).withSlot(at, (slot) => slot.copyWith(track: () => track.id));
  }
  return now;
}

/// A working weight that stays until the lifter changes it.
TrackForm newTrack(SlotForm slot) => TrackForm(
  id: 'track-${newId()}',
  start: const StartFormAsk(),
  stages: [StageForm(id: 'sets', name: typedText(''), groups: const [], rules: const [])],
);

/// The exercise at [at] with a max of its own.
PlanDraft withOwnLift(PlanDraft draft, SlotAt at) {
  final slot = draft.slot(at)!;
  final known = draft.lift(slot.exercise);
  final now = known != null
      ? draft
      : draft.withBase(
          (base) => base.copyWith(
            lifts: [
              ...base.lifts,
              LiftForm(
                id: slot.exercise,
                name: slot.name,
                max: LiftMaxFormOwn(kind: usualKind(draft)),
              ),
            ],
          ),
        );
  return now.withSlot(at, (slot) => slot.copyWith(lift: () => slot.exercise));
}

/// The day at [at] as it was read from its text.
PlanDraft withDayRead(PlanDraft draft, DayAt at, DayForm day) {
  var now = draft.withDay(at, (_) => day);
  for (final (i, slot) in day.slots.indexed) {
    if (slot.groups.isNotEmpty) now = withSets(now, at.slot(i), slot.groups);
  }
  return now.tidied();
}

// ---- One group ----

enum SetField { sets, reps, weight, rpe }

/// Which number of the table is typed into. [typed] is null until the first key, which
/// replaces what was there.
class SetCursor {
  const SetCursor(this.group, this.field, {this.part = 0, this.typed});

  final int group;
  final SetField field;

  /// The second number of a range.
  final int part;
  final String? typed;

  SetCursor withTyped(String typed) => SetCursor(group, field, part: part, typed: typed);
}

enum RepsKind { exact, range, atLeast, seconds }

RepsKind repsKind(Reps reps) => switch (reps) {
  RepsRange() => RepsKind.range,
  RepsAmrap() => RepsKind.atLeast,
  RepsSeconds() => RepsKind.seconds,
  _ => RepsKind.exact,
};

/// The lower number of the reps; what was held for seconds has none.
int? _least(Reps reps) => switch (reps) {
  RepsFixed(:final reps) => reps,
  RepsRange(:final min) => min,
  RepsAmrap(:final min) => min,
  _ => null,
};

Reps repsAs(Reps reps, RepsKind kind) {
  if (repsKind(reps) == kind) return reps;
  final least = _least(reps) ?? 8;
  return switch (kind) {
    RepsKind.exact => RepsFixed(reps: least),
    RepsKind.range => RepsRange(min: least, max: least + (least < 6 ? 2 : 4)),
    RepsKind.atLeast => RepsAmrap(min: least),
    RepsKind.seconds => const RepsSeconds(seconds: 30),
  };
}

/// Whether the reps have a second number to type.
bool hasUpper(Reps reps) => reps is RepsRange || reps is RepsAmrap && reps.cap != null;

/// 90% of the top set, and 88% after RPE 9 or more.
const usualRated = RatedForm(percent: 10, hard: 12);

/// "10% less" is a share of 90%, and the other way round.
double shareLeft(double percent) => double.parse((100 - percent).toStringAsFixed(2));

/// Whether the weight comes from the top set, always or once that is rated.
bool followsTopSet(GroupForm group) => group.rated != null || group.load is LoadFormBackOff;

/// Whether the sets at [at] can depend on how hard the top set before them was.
bool canBeRated(List<GroupForm> groups, int at) {
  bool work(GroupForm group) => group.role is RoleWork;
  return groups[at].rated != null ||
      work(groups[at]) && groups.take(at).any((group) => work(group) && !followsTopSet(group));
}

/// A back-off that weighs the same with and without a rating, but after a hard top set.
bool isPlainRated(GroupForm group) => switch ((group.load, group.rated)) {
  (LoadFormBackOff(:final percent), final rated?) => percent == rated.percent,
  _ => false,
};

enum LoadKind { ofMax, kg, lb, backOff, working, open }

LoadKind loadKind(LoadForm load) => switch (load) {
  LoadFormOfMax() => LoadKind.ofMax,
  LoadFormFixed(:final weight) => weight.unit is WeightUnitKg ? LoadKind.kg : LoadKind.lb,
  LoadFormBackOff() => LoadKind.backOff,
  LoadFormOfWorking() => LoadKind.working,
  _ => LoadKind.open,
};

/// The load as another kind, with a number to start from.
LoadForm loadAs(LoadForm load, LoadKind kind) {
  if (loadKind(load) == kind) return load;
  Weight weight(WeightUnit unit, double bar) =>
      Weight(value: load is LoadFormFixed ? load.weight.value : bar, unit: unit);
  return switch (kind) {
    LoadKind.ofMax => const LoadFormOfMax(percent: 75),
    LoadKind.kg => LoadFormFixed(weight: weight(const WeightUnitKg(), 20)),
    LoadKind.lb => LoadFormFixed(weight: weight(const WeightUnitLbs(), 45)),
    LoadKind.backOff => const LoadFormBackOff(percent: 10),
    LoadKind.working => const LoadFormOfWorking(percent: 100),
    LoadKind.open => const LoadFormOpen(),
  };
}

/// [group] with [text] typed at the cursor.
GroupForm withTyped(GroupForm group, SetCursor cursor, String text) {
  final value = double.tryParse(text) ?? 0;
  final whole = value.truncate();
  switch (cursor.field) {
    case SetField.sets:
      return group.copyWith(sets: whole);
    case SetField.reps:
      return group.copyWith(
        reps: switch (group.reps) {
          RepsRange(:final max) when cursor.part == 0 => RepsRange(min: whole, max: max),
          RepsRange(:final min) => RepsRange(min: min, max: whole),
          RepsAmrap(:final cap) when cursor.part == 0 => RepsAmrap(min: whole, cap: cap),
          RepsAmrap(:final min) => RepsAmrap(min: min, cap: whole),
          RepsSeconds() => RepsSeconds(seconds: whole),
          _ => RepsFixed(reps: whole),
        },
      );
    case SetField.weight:
      final rated = isPlainRated(group) ? group.rated!.copyWith(percent: value) : group.rated;
      return group.copyWith(
        rated: () => rated,
        load: switch (group.load) {
          LoadFormFixed(:final weight) => LoadFormFixed(
            weight: Weight(value: value, unit: weight.unit),
          ),
          LoadFormOfMax() => LoadFormOfMax(percent: value),
          LoadFormBackOff() => LoadFormBackOff(percent: value),
          LoadFormOfWorking() => LoadFormOfWorking(percent: value),
          final load => load,
        },
      );
    case SetField.rpe:
      return group;
  }
}

/// The cell after the cursor: what has a number to type, row by row. Null after the last.
SetCursor? nextCell(List<GroupForm> groups, SetCursor cursor) {
  final group = groups[cursor.group];
  switch (cursor.field) {
    case SetField.sets:
      return SetCursor(cursor.group, SetField.reps);
    case SetField.reps when cursor.part == 0 && hasUpper(group.reps):
      return SetCursor(cursor.group, SetField.reps, part: 1);
    case SetField.reps when group.load is! LoadFormOpen:
      return SetCursor(cursor.group, SetField.weight);
    default:
      final next = cursor.group + 1;
      return next < groups.length ? SetCursor(next, SetField.sets) : null;
  }
}

/// One more group of work sets: like the last one.
List<GroupForm> withMoreSets(List<GroupForm> groups) => [
  ...groups,
  groups.where((group) => group.role is RoleWork).lastOrNull ??
      const GroupForm(
        role: RoleWork(),
        sets: 3,
        untilRpe: false,
        reps: RepsFixed(reps: 5),
        load: LoadFormOpen(),
        drops: [],
      ),
];

/// One more warm-up after the others, before the work sets.
List<GroupForm> withWarmup(List<GroupForm> groups) {
  final at = groups.lastIndexWhere((group) => group.role is RoleWarmup) + 1;
  final work = groups.where((group) => group.role is RoleWork).firstOrNull;
  final last = at == 0 ? null : groups[at - 1];
  return inserted(groups, at, [
    last ??
        GroupForm(
          role: const RoleWarmup(),
          sets: 1,
          untilRpe: false,
          reps: const RepsFixed(reps: 5),
          load: switch (work?.load) {
            LoadFormOfMax() => const LoadFormOfMax(percent: 50),
            LoadFormOfWorking() => const LoadFormOfWorking(percent: 50),
            _ => const LoadFormOpen(),
          },
          drops: const [],
        ),
  ]);
}
