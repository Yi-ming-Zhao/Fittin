/// A program in plain words: its weeks, its sets, and how its weights move. Every number
/// here comes from the core's `ProgramView`; nothing is calculated for training.
library;

import '../../app/format.dart';
import '../../app/format.dart' as fmt;
import '../../app/strings.dart';
import '../../bridge/core.dart';
import 'plans_strings.dart';

// ---- Weeks ----

/// Weeks next to each other with the same days: "Weeks 1–12". From 1, over all blocks.
class WeekSpan {
  WeekSpan(this.first, this.week, this.block) : last = first;

  final int first;
  int last;
  final WeekView week;
  final BlockView block;

  bool holds(int number) => number >= first && number <= last;
}

List<WeekSpan> weekSpans(ProgramView program) {
  final spans = <WeekSpan>[];
  var number = 0;
  for (final block in program.blocks) {
    for (final week in block.weeks) {
      number++;
      final open = spans.isEmpty ? null : spans.last;
      if (open != null && open.block == block && _sameWeek(open.week, week)) {
        open.last = number;
      } else {
        spans.add(WeekSpan(number, week, block));
      }
    }
  }
  return spans;
}

bool _sameList<T>(List<T> a, List<T> b, bool Function(T, T) same) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!same(a[i], b[i])) return false;
  }
  return true;
}

bool _sameWeek(WeekView a, WeekView b) =>
    a.kind == b.kind &&
    _sameList(
      a.days,
      b.days,
      (x, y) =>
          x.name == y.name &&
          _sameList(
            x.slots,
            y.slots,
            (p, q) => p.exercise == q.exercise && _sameList(p.groups, q.groups, (g, h) => g == h),
          ),
    );

String? weekKindText(Strings s, WeekKind kind) => switch (kind) {
  WeekKindDeload() => s.ps('kindDeload'),
  WeekKindTaper() => s.ps('kindTaper'),
  WeekKindTest() => s.ps('kindTest'),
  _ => null,
};

String spanText(Strings s, WeekSpan span, {bool kind = true}) {
  final name = span.first == span.last
      ? s.ps('week1', {'i': span.first})
      : s.ps('weekSpan', {'i': span.first, 'j': span.last});
  final what = kind ? weekKindText(s, span.week.kind) : null;
  return what == null ? name : '$name · $what';
}

/// The week of the run counted over all blocks, from 1.
int runWeek(ProgramView program, RunView run) {
  var before = 0;
  for (var i = 0; i < run.block && i < program.blocks.length; i++) {
    before += program.blocks[i].weeks.length;
  }
  return before + run.week + 1;
}

/// The week of a place, counted over all blocks, from 1.
int placeWeek(ProgramView program, DayPlace place) =>
    program.blocks.take(place.block).fold(0, (sum, block) => sum + block.weeks.length) +
    place.week +
    1;

// ---- Maxes ----

String shortKind(Strings s, MaxKind kind) => s.ps(switch (kind) {
  MaxKindTrainingMax() => 'kTm',
  MaxKindOneRepMax() => 'kOneRm',
  MaxKindFiveRepMax() => 'kFiveRm',
  _ => 'kOther',
});

/// Chinese kinds carry spaces for the middle of a sentence; they go at its edges, and after
/// a full-width bracket, which has its own room ("做 3 × 10（重新开始）时").
String _tidy(String text) => text.trim().replaceAll(RegExp(' {2,}'), ' ').replaceAll('） ', '）');

/// The maxes the program takes weights from, and those that only help to suggest a weight
/// where the lifter chooses it.
({List<MaxView> needed, List<MaxView> optional}) splitMaxes(ProgramView program) => (
  needed: [...program.maxes.where((max) => max.needed)],
  optional: [...program.maxes.where((max) => !max.needed)],
);

/// A share as the page says it: whole percents, or a half when the plan really has one. The
/// weight itself is worked out by the core from the exact share.
String planPercent(double share) {
  final halves = share * 200;
  final exact = (halves - halves.round()).abs() < 0.01;
  return percent(exact ? halves.round() / 200 : (share * 100).round() / 100);
}

// ---- Sets ----

/// Equal sets on one line: "3 × 5+" and where their weight comes from.
class SetLine {
  const SetLine(this.sets, this.load);

  final String sets;
  final String load;
}

String planReps(Strings s, Reps reps, {bool afterFixed = false}) => switch (reps) {
  RepsSeconds(:final seconds) => s.ps('seconds', {'n': seconds}),
  _ => repsText(s, reps, afterFixed: afterFixed),
};

TrackView? trackOf(ProgramView program, String? id) {
  for (final track in program.tracks) {
    if (track.id == id) return track;
  }
  return null;
}

/// What follows a set without a rest: "then 8 at −25%, 12 at 15 kg". Null when nothing does.
String? dropsText(Strings s, List<DropForm> drops) {
  if (drops.isEmpty) return null;
  final parts = [
    for (final DropForm(:reps, :load) in drops)
      s.ps('dropPart', {'reps': reps, 'load': dropLoadText(load)}),
  ];
  return s.ps('dropsThen', {'drops': parts.join(s.ps('dropComma'))});
}

String dropLoadText(DropLoadForm load) => switch (load) {
  DropLoadFormLess(:final percent) => '−${number1(percent)}%',
  DropLoadFormFixed(:final weight) => weightText(weight),
  _ => '?',
};

/// Where the weight of a group comes from.
///
/// [first] is for the first workout itself: "85% of your 5RM", not "Starts at …".
String loadText(
  Strings s,
  ProgramView program,
  SlotView slot,
  GroupView group, {
  bool first = false,
}) {
  final load = _loadText(s, program, slot, group, first: first);
  final rated = group.rated;
  if (rated == null) return load;
  final shares = {'a': planPercent(rated.share), 'b': planPercent(rated.hard)};
  // A back-off that is the same without a rating.
  if (group.load case PlanLoadOfTopSet(:final share) when (share - rated.share).abs() < 0.0005) {
    return s.ps('loadRated', shares);
  }
  return '$load · ${s.ps('loadOnceRated', shares)}';
}

String _loadText(
  Strings s,
  ProgramView program,
  SlotView slot,
  GroupView group, {
  required bool first,
}) {
  String ofMax(String own, String other, double share, String lift, MaxKind kind) {
    final values = {'pct': planPercent(share), 'kind': shortKind(s, kind), 'lift': liftName(lift)};
    // Its own max needs no name; the max of another lift does.
    // A max the program derives itself ("Leg Press") is not one the lifter enters.
    if (!program.maxes.any((max) => max.name == lift)) return _tidy(s.ps('loadOfItsMax', values));
    return _tidy(s.ps(_isOwn(program, slot.exercise, lift) ? own : other, values));
  }

  switch (group.load) {
    case PlanLoadOfMax(:final share, :final lift, :final kind):
      return ofMax('loadOfMax', 'loadOfLift', share, lift, kind);
    case PlanLoadFixed(:final weight):
      return weightText(weight);
    case PlanLoadOfTopSet(:final share):
      return s.ps('loadTop', {'pct': planPercent(share)});
    case PlanLoadOfWorking(:final share):
      if ((share - 1).abs() > 0.0005) return s.ps('loadWorking', {'pct': planPercent(share)});
      switch (trackOf(program, slot.track)?.start) {
        case TrackStartOfMax(:final share, :final lift, :final kind):
          return first
              ? ofMax('loadOfMax', 'loadOfLift', share, lift, kind)
              : ofMax('loadStartOfMax', 'loadStartOfLift', share, lift, kind);
        case TrackStartWeight(:final weight):
          return s.ps('loadStart', {'w': weightText(weight)});
        case TrackStartOfTrack(:final share, :final track):
          return s.ps('loadStartOfTrack', {'pct': planPercent(share), 'track': track});
        default:
          return s.ps('loadAsk');
      }
    default:
      return s.ps('loadOpen');
  }
}

/// The max the first weight of [slot] needs when it is not in [entered]: "5RM not entered".
/// Null when the slot needs none, or has it.
String? missingMax(Strings s, ProgramView program, SlotView slot, List<LiftMax> entered) {
  final group = slot.groups.where((group) => group.role is RoleWork).firstOrNull;
  if (group == null) return null;
  String? missing(String lift, MaxKind kind) {
    final max = program.maxes.where((max) => max.name == lift).firstOrNull;
    if (max == null || entered.any((own) => own.lift == max.lift)) return null;
    return _tidy(
      s.ps(_isOwn(program, slot.exercise, lift) ? 'srcMissing' : 'srcMissingLift', {
        'kind': shortKind(s, kind),
        'lift': liftName(lift),
      }),
    );
  }

  String? ofTrack(String? id, Set<String> seen) {
    if (id == null || !seen.add(id)) return null;
    return switch (trackOf(program, id)?.start) {
      TrackStartOfMax(:final lift, :final kind) => missing(lift, kind),
      TrackStartOfTrack(:final track) => ofTrack(track, seen),
      _ => null,
    };
  }

  return switch (group.load) {
    PlanLoadOfMax(:final lift, :final kind) => missing(lift, kind),
    PlanLoadOfWorking() => ofTrack(slot.track, {}),
    _ => null,
  };
}

/// Where a first weight that the plan does not give comes from: "From 100 kg × 5 on 3 Dec,
/// 10 % lighter". Null when the plan gives it, or when there is nothing to say.
String? firstWeightText(Strings s, FirstWeight first) => switch (first.source) {
  FirstWeightSourceSuggested(:final value) => _suggestionText(s, value),
  FirstWeightSourceUnknown(why: NoSuggestionMachine()) => s.ps('noMachine'),
  _ => null,
};

String _suggestionText(Strings s, Suggestion from) {
  final less = number(from.lessPercent);
  return switch (from.basis) {
    SuggestionBasisSameReps() => s.ps('sugSet', {
      'set': shortSet(s, from.done),
      'date': shortDateText(s, at(from.doneAt)),
      'p': less,
    }),
    SuggestionBasisMainLift(:final lift) => s.ps('sugLift', {'lift': lift.name, 'p': less}),
    _ => s.ps('sugMax', {
      'max': from.max == null ? shortSet(s, from.done) : estimateText(from.max!),
      'p': less,
    }),
  };
}

/// Whether the max called [lift] is the exercise's own: by id ("OHP" is `overhead_press`), or
/// by name.
bool _isOwn(ProgramView program, ExerciseName exercise, String lift) {
  if (exercise.id == lift) return true;
  if (program.maxes.any((max) => max.name == lift && max.lift == exercise.id)) return true;
  final a = exercise.name.toLowerCase(), b = liftName(lift).toLowerCase();
  return a == b || a.contains(b) || b.contains(a);
}

/// The work sets of a slot, equal ones together; warm-ups are counted by [warmupSets].
List<SetLine> setLines(Strings s, ProgramView program, SlotView slot) {
  final groups = [...slot.groups.where((group) => group.role is RoleWork)];
  final lines = <SetLine>[];
  for (var i = 0; i < groups.length; i++) {
    final group = groups[i];
    var sets = group.sets, reps = group.reps;
    final notes = <String>[];
    // "2 × 5, then 1 × 5+" is one line: "3 × 5+".
    if (i + 1 < groups.length) {
      final next = groups[i + 1];
      final last = next.reps;
      if (reps is RepsFixed &&
          last is RepsAmrap &&
          last.min == reps.reps &&
          next.sets == 1 &&
          next.load == group.load &&
          next.rated == group.rated &&
          next.rpe == group.rpe &&
          group.drops.isEmpty &&
          next.drops.isEmpty) {
        sets += 1;
        reps = last;
        notes.add(s.ps('lastAmrap'));
        i++;
      }
    }
    if (reps is RepsAmrap && notes.isEmpty) notes.add(s.ps('amrap'));
    if (dropsText(s, group.drops) case final drops?) notes.add(drops);
    final rpe = group.rpe;
    var load = loadText(s, program, slot, group);
    if (rpe != null) {
      final shown = {'rpe': number(rpe)};
      if (group.untilRpe) {
        notes.insert(0, s.ps('untilRpe', shown));
      } else if (group.load is PlanLoadOpen && group.rated == null) {
        load = s.ps('loadOpenRpe', shown);
      } else {
        notes.insert(0, s.ps('rpe', shown));
      }
    }
    lines.add(SetLine('$sets × ${planReps(s, reps)}', [load, ...notes].join(' · ')));
  }
  return lines;
}

int warmupSets(SlotView slot) => slot.groups
    .where((group) => group.role is RoleWarmup)
    .fold(0, (sum, group) => sum + group.sets);

// ---- Progression ----

enum MoveKind { up, step, reset, note }

/// One sentence of the progression card, with the direction its mark shows.
class Move {
  const Move(this.kind, this.text);

  final MoveKind kind;
  final String text;

  @override
  bool operator ==(Object other) => other is Move && other.kind == kind && other.text == text;

  @override
  int get hashCode => Object.hash(kind, text);
}

/// Lifts that move the same way: who, the steps of their ladder, and the sentences.
class ProgressGroup {
  ProgressGroup(this.names, this.steps, this.moves);

  final List<String> names;
  final List<String> steps;
  final List<Move> moves;

  /// The first names say who; the rest are a tap away.
  bool get isLong => names.length > 4;

  String title(Strings s, {bool all = false}) {
    if (all || !isLong) return names.join(s.ps('names'));
    return s.ps('andMore', {
      'names': names.take(3).join(s.ps('names')),
      'n': names.length - 3,
      'all': names.length,
    });
  }
}

String conditionText(Strings s, Condition condition, {Condition? before}) => switch (condition) {
  ConditionAllSetsDone() || ConditionTotalRepsDone() => s.ps('whenAllDone'),
  ConditionAnySetMissed() => s.ps('whenMissedAny'),
  ConditionTopOfRange() => s.ps('whenTopOfRange'),
  ConditionLastSetReps(:final atLeast) => s.ps('whenLastSet', {'n': atLeast}),
  ConditionRpeAtMost(:final rpe) => s.ps('whenRpeAtMost', {'rpe': number(rpe)}),
  ConditionRpeAsPlanned() => s.ps('whenRpePlanned'),
  ConditionAlways() => switch (before) {
    null => s.ps('whenAlways'),
    ConditionAllSetsDone() || ConditionTotalRepsDone() => s.ps('whenMissed'),
    _ => s.ps('whenElse'),
  },
  _ => s.ps('whenElse'),
};

bool _choosesWeight(StageView stage) {
  final work = stage.groups.where((group) => group.role is RoleWork);
  return work.isNotEmpty && work.every((group) => group.load is PlanLoadOpen);
}

(MoveKind, String) _actions(Strings s, List<Action> actions, List<StageView> stages, int at) {
  if (actions.isEmpty) return (MoveKind.note, s.ps('thenNothing'));
  if (actions case [ActionTakeLifted(:final share), ActionGoToStage(:final stage)] when share < 1) {
    return (
      MoveKind.reset,
      s.ps('thenRestart', {'pct': planPercent(share), 'stage': stageText(stage)}),
    );
  }
  var kind = MoveKind.note;
  final parts = <String>[];
  for (final action in actions) {
    switch (action) {
      case ActionAdd(:final weight):
        kind = MoveKind.up;
        parts.add(s.ps('thenAdd', {'w': weightText(weight)}));
      case ActionSubtract(:final weight):
        kind = MoveKind.reset;
        parts.add(s.ps('thenSubtract', {'w': weightText(weight)}));
      case ActionScale(:final share):
        kind = MoveKind.reset;
        parts.add(s.ps('thenScale', {'pct': planPercent(share)}));
      case ActionTakeLifted(:final share):
        if (kind == MoveKind.note) kind = share < 1 ? MoveKind.reset : MoveKind.note;
        parts.add(
          (share - 1).abs() < 0.0005
              ? s.ps('thenLiftedAll')
              : s.ps('thenLifted', {'pct': planPercent(share)}),
        );
      case ActionGoToStage(:final stage):
        final next = at + 1 < stages.length ? stages[at + 1] : null;
        final name = stageText(stage);
        if (next != null && next.name == stage && _choosesWeight(next)) {
          kind = MoveKind.reset;
          parts.add(s.ps('thenNew', {'stage': name}));
        } else if (next != null && next.name == stage) {
          kind = MoveKind.step;
          parts.add(actions.length == 1 ? s.ps('thenNext') : s.ps('thenStage', {'stage': name}));
        } else {
          if (kind != MoveKind.up) kind = MoveKind.reset;
          parts.add(s.ps('thenBack', {'stage': name}));
        }
      case ActionRaiseMax(kind: final max, :final by):
        kind = MoveKind.up;
        parts.add(_tidy(s.ps('thenRaise', {'kind': shortKind(s, max), 'w': weightText(by)})));
    }
  }
  return (kind, parts.join(s.ps('comma')));
}

/// The sentences of a track. A sentence that holds at one step of a longer ladder says
/// which; one that holds at several is said once.
List<Move> trackMoves(Strings s, TrackView track) {
  final stages = track.stages;
  final said = <String, ({MoveKind kind, String when, String then, List<int> at})>{};
  for (var i = 0; i < stages.length; i++) {
    // The entry step of a restart is the first step again: its sentences add nothing.
    if (i > 0 && stages[i].name == stages.first.name) continue;
    Condition? before;
    for (final rule in stages[i].rules) {
      final when = rule.when
          .map((condition) => conditionText(s, condition, before: before))
          .join(s.ps('and'));
      before = rule.when.first;
      final (kind, then) = _actions(s, rule.then, stages, i);
      final known = said['$when|$then'];
      if (known == null) {
        said['$when|$then'] = (kind: kind, when: when, then: then, at: [i]);
      } else {
        known.at.add(i);
      }
    }
  }
  return [
    for (final one in said.values)
      Move(
        one.kind,
        one.at.length > 1 || stages.length == 1
            ? s.ps('sentence', {'when': one.when, 'then': one.then})
            : _tidy(
                s.ps('atStage', {
                  'stage': stageText(stages[one.at.single].name),
                  'when': s.zh ? one.when : one.when[0].toLowerCase() + one.when.substring(1),
                  'then': one.then,
                }),
              ),
      ),
  ];
}

List<ProgressGroup> progression(Strings s, ProgramView program) {
  final groups = <ProgressGroup>[];

  // Lifts with weights that are a share of a max, week by week.
  final spans = <(MaxKind, int, double, int, double), List<String>>{};
  final shares = <String, (MaxKind, List<(int, double)>)>{};
  final mains = {for (final max in splitMaxes(program).needed) max.name};
  var number = 0;
  var byRpe = false;
  final raises = <String, ({MaxKind kind, List<Weight> by, List<Condition> when})>{};
  for (final block in program.blocks) {
    for (final week in block.weeks) {
      number++;
      for (final slot in week.days.expand((day) => day.slots)) {
        for (final group in slot.groups.where((group) => group.role is RoleWork)) {
          final load = group.load;
          if (load is PlanLoadOpen && group.rpe != null) byRpe = true;
          if (load is! PlanLoadOfMax || !mains.contains(load.lift)) continue;
          final list = shares.putIfAbsent(load.lift, () => (load.kind, [])).$2;
          if (list.isNotEmpty && list.last.$1 == number) {
            if (load.share > list.last.$2) list.last = (number, load.share);
          } else {
            list.add((number, load.share));
          }
        }
        for (final rule in slot.rules) {
          for (final action in rule.then.whereType<ActionRaiseMax>()) {
            raises
                .putIfAbsent(
                  action.lift,
                  () => (kind: action.kind, by: <Weight>[], when: rule.when),
                )
                .by
                .add(action.by);
          }
        }
      }
    }
  }
  for (final MapEntry(key: lift, value: (kind, list)) in shares.entries) {
    final top = list.reduce((a, b) => b.$2 > a.$2 ? b : a);
    spans.putIfAbsent((kind, list.first.$1, list.first.$2, top.$1, top.$2), () => []).add(lift);
  }
  for (final MapEntry(key: (kind, from, low, to, high), value: lifts) in spans.entries) {
    final values = {
      'kind': shortKind(s, kind),
      'a': planPercent(low),
      'i': from,
      'b': planPercent(high),
      'j': to,
    };
    groups.add(
      ProgressGroup(
        [...lifts.map(liftName)],
        const [],
        [Move(MoveKind.up, _tidy(s.ps(from == to ? 'shareSame' : 'shareSpan', values)))],
      ),
    );
  }

  // Tracks that move the same way are one group.
  final tracks = <String, ProgressGroup>{};
  // The main lifts, which start from a max, before the ones the lifter picks a weight for.
  final ordered = [
    ...program.tracks.where((track) => track.start is TrackStartOfMax),
    ...program.tracks.where((track) => track.start is! TrackStartOfMax),
  ];
  for (final track in ordered) {
    final moves = trackMoves(s, track);
    final steps = <String>[];
    for (final stage in track.stages) {
      final name = stageText(stage.name);
      if (track.stages.length > 1 && !steps.contains(name)) steps.add(name);
    }
    final key = [...steps, '|', for (final move in moves) move.text].join('\n');
    final group = tracks.putIfAbsent(key, () => ProgressGroup([], steps, moves));
    if (!group.names.contains(track.name)) group.names.add(track.name);
  }
  if (tracks.length == 1 && shares.isEmpty && program.tracks.length > 3) {
    final only = tracks.values.single;
    groups.add(ProgressGroup([s.ps('everyExercise')], only.steps, only.moves));
  } else {
    groups.addAll(tracks.values);
  }

  if (raises.isNotEmpty) {
    final all = [for (final raise in raises.values) ...raise.by]
      ..sort((a, b) => a.value.compareTo(b.value));
    final low = all.first, high = all.last;
    final first = raises.values.first;
    final amount = low.value == high.value || low.unit != high.unit
        ? weightText(high)
        : '${fmt.number(low.value)}–${weightText(high)}';
    groups.add(
      ProgressGroup(
        [s.ps('accessories')],
        const [],
        [
          Move(MoveKind.note, s.ps('byRpe')),
          Move(
            MoveKind.up,
            s.ps('sentence', {
              'when': first.when.map((one) => conditionText(s, one)).join(s.ps('and')),
              'then': _tidy(s.ps('thenRaise', {'kind': shortKind(s, first.kind), 'w': amount})),
            }),
          ),
        ],
      ),
    );
  } else if (byRpe) {
    groups.add(
      ProgressGroup([s.ps('accessories')], const [], [Move(MoveKind.note, s.ps('byRpe'))]),
    );
  }
  if (groups.isEmpty) {
    groups.add(
      ProgressGroup([s.ps('everyExercise')], const [], [Move(MoveKind.note, s.ps('noRules'))]),
    );
  }
  return groups;
}

/// "Week 13 is a test week. After week 13 it starts again."
String cycleText(Strings s, ProgramView program) {
  final parts = <String>[];
  var number = 0;
  for (final week in program.blocks.expand((block) => block.weeks)) {
    number++;
    if (week.kind is WeekKindTest) parts.add(s.ps('testWeek', {'i': number}));
  }
  parts.add(s.pn(program.program.ends ? 'endsAfter' : 'repeatsAfter', number));
  return parts.join(s.zh ? '' : ' ');
}

// ---- The first weights ----

/// "3 × 5+": the sets that are done at the first weight.
String plannedSets(Strings s, List<PlannedSet> work) {
  final first = work.first;
  bool same(PlannedSet set) {
    final a = first.target, b = set.target;
    return a is TargetLoad && b is TargetLoad
        ? sameWeight(a.value.weight, b.value.weight)
        : a.runtimeType == b.runtimeType;
  }

  final sets = [...work.takeWhile(same)];
  final last = sets.last.reps;
  final open = last is RepsAmrap && last.min == minReps(first.reps);
  final reps = planReps(s, open ? last : first.reps, afterFixed: first.reps is! RepsAmrap);
  return '${sets.length} × $reps';
}

/// Where the first weight of [slot] comes from: "85% of your 5RM"; null when the lifter
/// chooses it.
String? sourceText(Strings s, ProgramView program, SlotView? slot, PlannedSet set) {
  final target = set.target;
  if (target is! TargetLoad) {
    return set.rpe == null ? null : s.ps('loadOpenRpe', {'rpe': fmt.number(set.rpe!)});
  }
  if (target.value.why case WhyRpe(:final rpe)) {
    return s.ps('srcRpe', {'rpe': fmt.number(rpe)});
  }
  final group = slot?.groups.where((group) => group.role is RoleWork).firstOrNull;
  return group == null ? s.ps('srcPlan') : loadText(s, program, slot!, group, first: true);
}
