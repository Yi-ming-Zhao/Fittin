/// A plan while it is changed. The core keeps every week on its own; here equal weeks in a
/// row are one [WeekRun], so that a change to "Weeks 1–12" changes all twelve.
library;

import 'package:flutter/foundation.dart';

import '../../../bridge/core.dart' hide listEquals;

/// Equal weeks in a row. Only their names may differ.
@immutable
class WeekRun {
  const WeekRun(this.week, this.names);

  /// The first of them.
  final WeekForm week;

  /// The name of each week.
  final List<EditText> names;

  int get times => names.length;

  WeekRun withWeek(WeekForm week) => WeekRun(week, [week.name, ...names.skip(1)]);

  Iterable<WeekForm> get weeks => names.map((name) => week.copyWith(name: name));
}

@immutable
class BlockDraft {
  const BlockDraft({required this.name, required this.review, required this.runs});

  final EditText name;
  final List<ReviewForm> review;
  final List<WeekRun> runs;

  BlockDraft copyWith({EditText? name, List<ReviewForm>? review, List<WeekRun>? runs}) =>
      BlockDraft(name: name ?? this.name, review: review ?? this.review, runs: runs ?? this.runs);
}

/// Where a run of weeks is, a day of it, an exercise of the day. From 0.
@immutable
class RunAt {
  const RunAt(this.block, this.run);

  final int block;
  final int run;

  DayAt day(int day) => DayAt(this, day);

  @override
  bool operator ==(Object other) => other is RunAt && other.block == block && other.run == run;

  @override
  int get hashCode => Object.hash(block, run);
}

@immutable
class DayAt {
  const DayAt(this.run, this.day);

  final RunAt run;
  final int day;

  SlotAt slot(int slot) => SlotAt(this, slot);

  @override
  bool operator ==(Object other) => other is DayAt && other.run == run && other.day == day;

  @override
  int get hashCode => Object.hash(run, day);
}

@immutable
class SlotAt {
  const SlotAt(this.day, this.slot);

  final DayAt day;
  final int slot;

  RunAt get run => day.run;

  @override
  bool operator ==(Object other) => other is SlotAt && other.day == day && other.slot == slot;

  @override
  int get hashCode => Object.hash(day, slot);
}

EditText typedText(String text) => EditText(text: text, saved: const {});

/// [list] with the item at [at] replaced.
List<T> replaced<T>(List<T> list, int at, T item) => [
  for (final (i, old) in list.indexed) i == at ? item : old,
];

/// [list] with [items] put in before [at].
List<T> inserted<T>(List<T> list, int at, Iterable<T> items) => [
  ...list.take(at),
  ...items,
  ...list.skip(at),
];

List<T> without<T>(List<T> list, int at) => [
  for (final (i, item) in list.indexed)
    if (i != at) item,
];

/// [list] with the item at [from] moved to [to], the place it has afterwards.
List<T> moved<T>(List<T> list, int from, int to) => inserted(without(list, from), to, [list[from]]);

@immutable
class PlanDraft {
  const PlanDraft(this.base, this.blocks);

  factory PlanDraft.of(ProgramForm form) => PlanDraft(form.copyWith(blocks: const []), [
    for (final block in form.blocks)
      BlockDraft(name: block.name, review: block.review, runs: _runs(block.weeks)),
  ]);

  static List<WeekRun> _runs(List<WeekForm> weeks) {
    final runs = <WeekRun>[];
    for (final week in weeks) {
      final last = runs.lastOrNull;
      if (last != null && last.week.kind == week.kind && listEquals(last.week.days, week.days)) {
        last.names.add(week.name);
      } else {
        runs.add(WeekRun(week, [week.name]));
      }
    }
    return runs;
  }

  /// Everything but the blocks.
  final ProgramForm base;
  final List<BlockDraft> blocks;

  ProgramForm get form => base.copyWith(
    blocks: [
      for (final block in blocks)
        BlockForm(
          name: block.name,
          weeks: [for (final run in block.runs) ...run.weeks],
          review: block.review,
        ),
    ],
  );

  // ---- Reading ----

  Iterable<RunAt> get runs sync* {
    for (final (b, block) in blocks.indexed) {
      for (var r = 0; r < block.runs.length; r++) {
        yield RunAt(b, r);
      }
    }
  }

  WeekRun? run(RunAt at) => blocks.elementAtOrNull(at.block)?.runs.elementAtOrNull(at.run);
  DayForm? day(DayAt at) => run(at.run)?.week.days.elementAtOrNull(at.day);
  SlotForm? slot(SlotAt at) => day(at.day)?.slots.elementAtOrNull(at.slot);

  TrackForm? track(String? id) => base.tracks.where((track) => track.id == id).firstOrNull;
  LiftForm? lift(String? id) => base.lifts.where((lift) => lift.id == id).firstOrNull;

  /// The first week of a run, from 1 over all blocks.
  int firstWeek(RunAt at) {
    var number = 1;
    for (final other in runs) {
      if (other == at) break;
      number += run(other)!.times;
    }
    return number;
  }

  /// The place of the first week of a run in its block, from 0, as the core counts.
  int weekInBlock(RunAt at) =>
      blocks[at.block].runs.take(at.run).fold(0, (sum, run) => sum + run.times);

  /// The run that has the week [week] of the block, both from 0.
  RunAt runOf(int block, int week) {
    var left = week;
    final all = blocks[block].runs;
    for (final (r, run) in all.indexed) {
      if (left < run.times) return RunAt(block, r);
      left -= run.times;
    }
    return RunAt(block, all.length - 1);
  }

  /// Every exercise of the plan with its place.
  Iterable<(SlotAt, SlotForm)> get slots sync* {
    for (final at in runs) {
      for (final (d, day) in run(at)!.week.days.indexed) {
        for (final (s, slot) in day.slots.indexed) {
          yield (at.day(d).slot(s), slot);
        }
      }
    }
  }

  /// The sets an exercise is done with: its own, or those of a step of its track.
  List<GroupForm> groupsOf(SlotForm slot, {int stage = 0}) => slot.groups.isNotEmpty
      ? slot.groups
      : track(slot.track)?.stages.elementAtOrNull(stage)?.groups ?? const [];

  /// Whether the sets come from the track, so that a change reaches every exercise on it.
  bool takesFromTrack(SlotForm slot) =>
      slot.groups.isEmpty &&
      (track(slot.track)?.stages.any((stage) => stage.groups.isNotEmpty) ?? false);

  /// The other exercises that get their sets from the same track.
  Iterable<SlotAt> sharing(SlotAt at) {
    final own = slot(at);
    if (own == null || !takesFromTrack(own)) return const [];
    return slots
        .where((one) => one.$1 != at && one.$2.track == own.track && one.$2.groups.isEmpty)
        .map((one) => one.$1);
  }

  // ---- Changing ----

  PlanDraft withBase(ProgramForm Function(ProgramForm) change) => PlanDraft(change(base), blocks);

  PlanDraft withBlock(int at, BlockDraft Function(BlockDraft) change) =>
      PlanDraft(base, replaced(blocks, at, change(blocks[at])));

  PlanDraft withRun(RunAt at, WeekRun Function(WeekRun) change) => withBlock(
    at.block,
    (block) => block.copyWith(runs: replaced(block.runs, at.run, change(block.runs[at.run]))),
  );

  PlanDraft withDays(RunAt at, List<DayForm> Function(List<DayForm>) change) =>
      withRun(at, (run) => run.withWeek(run.week.copyWith(days: change(run.week.days))));

  PlanDraft withDay(DayAt at, DayForm Function(DayForm) change) =>
      withDays(at.run, (days) => replaced(days, at.day, change(days[at.day])));

  PlanDraft withSlots(DayAt at, List<SlotForm> Function(List<SlotForm>) change) =>
      withDay(at, (day) => day.copyWith(slots: change(day.slots)));

  PlanDraft withSlot(SlotAt at, SlotForm Function(SlotForm) change) =>
      withSlots(at.day, (slots) => replaced(slots, at.slot, change(slots[at.slot])));

  /// Every exercise of the plan changed the same way.
  PlanDraft withEverySlot(SlotForm Function(SlotForm) change) => PlanDraft(base, [
    for (final block in blocks)
      block.copyWith(
        runs: [
          for (final run in block.runs)
            run.withWeek(
              run.week.copyWith(
                days: [
                  for (final day in run.week.days) day.copyWith(slots: [...day.slots.map(change)]),
                ],
              ),
            ),
        ],
      ),
  ]);

  /// The track with other steps. Rules of single weeks that go to a step it does not have
  /// any more are left out with it.
  PlanDraft withSteps(TrackForm track) {
    final steps = {for (final stage in track.stages) stage.id};
    bool lost(RuleForm rule) =>
        rule.then.any((action) => action is ActionFormGoToStage && !steps.contains(action.stage));
    return withTrack(track).withEverySlot(
      (slot) => slot.track == track.id && slot.rules.any(lost)
          ? slot.copyWith(rules: [...slot.rules.where((rule) => !lost(rule))])
          : slot,
    );
  }

  PlanDraft withTrack(TrackForm track) => withBase(
    (base) => base.copyWith(
      tracks: base.tracks.any((one) => one.id == track.id)
          ? [for (final one in base.tracks) one.id == track.id ? track : one]
          : [...base.tracks, track],
    ),
  );

  /// Tracks no exercise is on any more are left out.
  PlanDraft tidied() {
    final used = {for (final (_, slot) in slots) slot.track};
    // A track may start from the weight of another one.
    for (var more = true; more;) {
      more = false;
      for (final track in base.tracks) {
        if (track.start case StartFormOfTrack(track: final other) when used.contains(track.id)) {
          more = used.add(other) || more;
        }
      }
    }
    if (base.tracks.every((track) => used.contains(track.id))) return this;
    return withBase(
      (base) => base.copyWith(tracks: [...base.tracks.where((track) => used.contains(track.id))]),
    );
  }

  /// The sets of a step, or of the exercise itself. Steps next to each other with the same
  /// sets are one table (the misses that are counted), and stay so.
  PlanDraft withGroups(SlotAt at, List<GroupForm> groups, {int stage = 0}) {
    final slot = this.slot(at)!;
    final track = this.track(slot.track);
    if (!takesFromTrack(slot) || track == null) {
      return withSlot(at, (slot) => slot.copyWith(groups: groups));
    }
    final before = track.stages[stage].groups;
    final (first, last) = tableOf(track, stage);
    return withTrack(
      track.copyWith(
        stages: [
          for (final (i, one) in track.stages.indexed)
            i < first || i > last || !listEquals(one.groups, before)
                ? one
                : one.copyWith(
                    groups: groups,
                    // A name that only says the sets follows them.
                    name: _saysSets.hasMatch(one.name.text) ? typedText('') : one.name,
                  ),
        ],
      ),
    );
  }

  /// The steps around [stage] with the same sets, first and last.
  static (int, int) tableOf(TrackForm track, int stage) {
    final groups = track.stages[stage].groups;
    var first = stage, last = stage;
    while (first > 0 && listEquals(track.stages[first - 1].groups, groups)) {
      first--;
    }
    while (last + 1 < track.stages.length && listEquals(track.stages[last + 1].groups, groups)) {
      last++;
    }
    return (first, last);
  }

  /// The first step of each table of a ladder.
  static List<int> tables(TrackForm track) => [
    for (var i = 0; i < track.stages.length; i++)
      if (tableOf(track, i).$1 == i) i,
  ];
}

/// "3×5+", "4 x 8-12": a name that repeats the sets.
final _saysSets = RegExp(r'^\s*\d+\s*[x×]\s*\d+(\s*[-–]\s*\d+)?\+?\s*$', caseSensitive: false);
