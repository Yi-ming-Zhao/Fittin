/// A plan that is being changed, in words: its weeks, its sets, how its weights move, and
/// what is wrong with it.
library;

import '../../../app/format.dart';
import '../../../bridge/core.dart';
import '../plan_words.dart';
import '../plans_strings.dart';
import 'editor_strings.dart';
import 'plan_draft.dart';
import 'slot_changes.dart';

// ---- Weeks ----

/// "Weeks 1–12", "Week 13 · Test".
String runText(Strings s, PlanDraft draft, RunAt at, {bool kind = true}) {
  final run = draft.run(at)!;
  final first = draft.firstWeek(at);
  final name = run.times == 1
      ? s.ps('week1', {'i': first})
      : s.ps('weekSpan', {'i': first, 'j': first + run.times - 1});
  final what = kind ? weekKindText(s, run.week.kind) : null;
  return what == null ? name : '$name · $what';
}

/// The name of a block, when it says more than the name of the plan (1.6 plans).
String? blockName(PlanDraft draft, int block) {
  final name = draft.blocks[block].name.text.trim();
  return name.isEmpty || name == draft.base.name.text.trim() ? null : name;
}

/// "Accumulation", or "Block 2" for one without a name.
String blockText(Strings s, PlanDraft draft, int block) =>
    blockName(draft, block) ?? s.es('blockN', {'n': block + 1});

String dayName(Strings s, DayForm day, int at) =>
    day.name.text.trim().isEmpty ? s.es('dayN', {'n': at + 1}) : day.name.text.trim();

// ---- Maxes ----

/// The max a lift rests on in the end.
MaxKind maxKind(PlanDraft draft, LiftForm lift) {
  var at = lift;
  for (var i = 0; i < draft.base.lifts.length; i++) {
    switch (at.max) {
      case LiftMaxFormOwn(:final kind):
        return kind;
      case LiftMaxFormOfLift(lift: final other):
        at = draft.lift(other) ?? at;
      default:
    }
  }
  return const MaxKindTrainingMax();
}

/// "5RM", "training max", without spaces around it.
String maxWord(Strings s, MaxKind kind) => shortKind(s, kind).trim();

/// What a percentage of an exercise is of: "5RM", or "Squat 5RM" for the max of another one.
String maxOf(Strings s, PlanDraft draft, SlotForm slot) {
  final lift = draft.lift(slot.lift);
  if (lift == null) return s.es('aMax');
  final kind = maxWord(s, maxKind(draft, lift));
  final name = liftName(lift.name.text);
  final own = lift.id == slot.exercise || name.toLowerCase() == slot.name.text.toLowerCase();
  return own ? kind : '$name $kind';
}

// ---- Sets ----

String repsForm(Strings s, Reps reps) => switch (reps) {
  RepsAmrap(:final min, :final cap?) => '$min–$cap+',
  _ => planReps(s, reps, afterFixed: true),
};

/// The weight of a group in two parts: the number, and what it is of, also in a word that
/// fits a narrow column.
({String value, String? of, String? short}) loadParts(
  Strings s,
  PlanDraft draft,
  SlotForm slot,
  GroupForm group,
) => switch (group.load) {
  LoadFormFixed(:final weight) => (
    value: number(weight.value),
    of: unitText(weight.unit),
    short: null,
  ),
  LoadFormOfMax(:final percent) => (
    value: '${number1(percent)}%',
    of: maxOf(s, draft, slot),
    short: switch (draft.lift(slot.lift)) {
      final lift? => maxWord(s, maxKind(draft, lift)),
      null => null,
    },
  ),
  LoadFormBackOff(:final percent) => (
    value: '−${number1(percent)}%',
    of: s.es('ofTop'),
    short: s.es('ofTopShort'),
  ),
  LoadFormOfWorking(:final percent) => (
    value: '${number1(percent)}%',
    of: s.es('ofWorking'),
    short: s.es('ofWorkingShort'),
  ),
  _ => (
    value: '—',
    of: s.es(group.rpe == null ? 'yourChoice' : 'byRpe'),
    short: group.rpe == null ? s.es('choiceShort') : null,
  ),
};

/// The same in one line: "85% of 5RM", "102.5 kg", "back-off −10%".
String loadLine(Strings s, PlanDraft draft, SlotForm slot, GroupForm group) => switch (group.load) {
  LoadFormFixed(:final weight) => weightText(weight),
  LoadFormOfMax(:final percent) => s.es('lineOfMax', {
    'pct': number1(percent),
    'max': maxOf(s, draft, slot),
  }),
  LoadFormBackOff(:final percent) => s.es('lineBackOff', {'pct': number1(percent)}),
  LoadFormOfWorking(:final percent) =>
    percent == 100 ? s.es('ofWorking') : s.es('lineOfWorking', {'pct': number1(percent)}),
  _ => s.es('yourChoice'),
};

/// "90%, or 88% after RPE 9 or more".
String ratedRule(Strings s, RatedForm rated) => s.es('ratedRule', {
  'a': number1(shareLeft(rated.percent)),
  'b': number1(shareLeft(rated.hard)),
});

/// [loadLine], and what the rating of the top set makes of it.
String _loadLine(Strings s, PlanDraft draft, SlotForm slot, GroupForm group) {
  final line = loadLine(s, draft, slot, group);
  final rated = group.rated;
  if (rated == null) return line;
  final shares = {'a': number1(shareLeft(rated.percent)), 'b': number1(shareLeft(rated.hard))};
  if (isPlainRated(group)) return s.ps('loadRated', shares);
  return '$line · ${s.ps('loadOnceRated', shares)}';
}

bool isWork(GroupForm group) => group.role is RoleWork;

/// The work sets in one line each, as "3 × 5+" and "85% of 5RM @8". Fixed sets with a last
/// one of as many reps as possible are one line.
List<({String sets, String load})> workLines(
  Strings s,
  PlanDraft draft,
  SlotForm slot,
  List<GroupForm> groups,
) {
  final work = [...groups.where(isWork)];
  final lines = <({String sets, String load})>[];
  for (var i = 0; i < work.length; i++) {
    final group = work[i];
    var sets = group.sets;
    var reps = group.reps;
    final next = work.elementAtOrNull(i + 1);
    if (reps case RepsFixed(reps: final fixed)) {
      if (next != null &&
          next.reps == RepsAmrap(min: fixed) &&
          next.sets == 1 &&
          next.load == group.load &&
          next.rated == group.rated &&
          next.rpe == group.rpe &&
          group.drops.isEmpty &&
          next.drops.isEmpty) {
        sets += 1;
        reps = next.reps;
        i++;
      }
    }
    final rpe = group.rpe;
    final drops = dropsText(s, group.drops);
    lines.add((
      sets: '${group.untilRpe ? '≤ ' : ''}$sets × ${repsForm(s, reps)}',
      load: [
        // With an RPE nobody needs to read that the weight is open.
        if (group.load is! LoadFormOpen || rpe == null || group.rated != null)
          _loadLine(s, draft, slot, group),
        if (rpe != null) s.ps(group.untilRpe ? 'untilRpe' : 'rpe', {'rpe': number(rpe)}),
        ?drops,
      ].join(' · '),
    ));
  }
  return lines;
}

/// How many sets these are.
int countSets(Iterable<GroupForm> groups) => groups.fold(0, (sum, group) => sum + group.sets);

// ---- How a weight moves ----

/// The sentences of a pattern.
List<Move> patternMoves(Strings s, PatternForm pattern) {
  Move add(String when, Weight weight) => Move(MoveKind.up, s.es(when, {'w': weightText(weight)}));
  return switch (pattern) {
    PatternFormOfMax(:final raise) => [
      Move(MoveKind.note, s.es('moveOfMax')),
      if (raise != null) add('moveRaise', raise),
    ],
    PatternFormStay() => [Move(MoveKind.note, s.es('moveStay'))],
    PatternFormAddWeight(:final add, :final back) => [
      Move(MoveKind.up, s.es('moveAdd', {'w': weightText(add)})),
      if (back == null)
        Move(MoveKind.note, s.es('moveMissNothing'))
      else
        Move(MoveKind.reset, s.en('moveBack', back.misses, {'pct': number1(back.lessPercent)})),
    ],
    PatternFormRepsFirst(:final add) => [
      Move(MoveKind.note, s.es('moveReps')),
      Move(MoveKind.up, s.es('moveRepsTop', {'w': weightText(add)})),
    ],
    PatternFormByRpe(:final add) => [
      Move(MoveKind.up, s.es('moveRpe', {'w': weightText(add)})),
      Move(MoveKind.note, s.es('moveRpeElse')),
    ],
    PatternFormSteps(:final add, :final lessPercent) => [
      Move(MoveKind.up, s.es('moveAdd', {'w': weightText(add)})),
      Move(MoveKind.step, s.es('moveStep')),
      Move(MoveKind.reset, s.es('moveStepLast', {'pct': number1(lessPercent)})),
    ],
    _ => [Move(MoveKind.note, s.es('moveChoose'))],
  };
}

/// Where the first working weight comes from.
String startWords(Strings s, PlanDraft draft, TrackForm track) => switch (track.start) {
  StartFormWeight(:final weight) => weightText(weight),
  StartFormOfMax(:final lift, :final percent) => switch (draft.lift(lift)) {
    null => '${number1(percent)}%',
    final lift => s.es('lineOfMax', {
      'pct': number1(percent),
      'max': '${liftName(lift.name.text)} ${maxWord(s, maxKind(draft, lift))}',
    }),
  },
  StartFormOfTrack(track: final other, :final percent) => s.es('lineOfMax', {
    'pct': number1(percent),
    'max': trackName(draft, other),
  }),
  _ => s.es('startAsk'),
};

/// A track is called by its first exercise.
String trackName(PlanDraft draft, String id) =>
    draft.slots.where((one) => one.$2.track == id).firstOrNull?.$2.name.text ?? '—';

/// A rule as a sentence: "All reps done: add 2.5 kg." [before] is the rule above it, which
/// "otherwise" is about; [stage] is the step it stands at.
Move ruleMove(
  Strings s,
  PlanDraft draft,
  RuleForm rule, {
  RuleForm? before,
  TrackForm? track,
  int stage = 0,
}) {
  var kind = MoveKind.note;
  final parts = <String>[];
  for (final action in rule.then) {
    switch (action) {
      case ActionFormAdd(:final weight):
        kind = MoveKind.up;
        parts.add(s.ps('thenAdd', {'w': weightText(weight)}));
      case ActionFormSubtract(:final weight):
        kind = MoveKind.reset;
        parts.add(s.ps('thenSubtract', {'w': weightText(weight)}));
      case ActionFormScale(:final percent):
        kind = MoveKind.reset;
        parts.add(s.ps('thenScale', {'pct': number1(percent)}));
      case ActionFormTakeLifted(:final percent):
        parts.add(
          percent == 100 ? s.ps('thenLiftedAll') : s.ps('thenLifted', {'pct': number1(percent)}),
        );
      case ActionFormGoToStage(stage: final to):
        final at = track?.stages.indexWhere((one) => one.id == to) ?? -1;
        if (kind == MoveKind.note) kind = at > stage ? MoveKind.step : MoveKind.reset;
        final name = at < 0 ? '—' : stageName(s, draft, track!, at);
        parts.add(s.ps(at > stage ? 'thenStage' : 'thenBack', {'stage': name}));
      case ActionFormRaiseMax(:final lift, :final by):
        kind = MoveKind.up;
        final max = draft.lift(lift);
        parts.add(
          s.es('thenRaiseOf', {
            'max': max == null
                ? '—'
                : '${liftName(max.name.text)} ${maxWord(s, maxKind(draft, max))}',
            'w': weightText(by),
          }),
        );
    }
  }
  final when = rule.when
      .map((one) => conditionText(s, one, before: before?.when.firstOrNull))
      .join(s.ps('and'));
  return Move(
    kind,
    s.ps('sentence', {
      'when': when,
      'then': parts.isEmpty ? s.ps('thenNothing') : parts.join(s.ps('comma')),
    }),
  );
}

/// Sets in short: "3 × 5+", "1 × 1 + 4 × 3"; null without work sets.
String? setsName(Strings s, PlanDraft draft, SlotForm slot, List<GroupForm> groups) {
  final lines = workLines(s, draft, slot, groups);
  return lines.isEmpty ? null : lines.map((line) => line.sets).join(' + ');
}

/// A step is called by its name, or by its sets: "4 × 3".
String stageName(Strings s, PlanDraft draft, TrackForm track, int at) {
  final stage = track.stages[at];
  final name = stage.name.text.trim();
  if (name.isNotEmpty) return stageText(name);
  final slot = draft.slots.where((one) => one.$2.track == track.id).firstOrNull?.$2;
  final sets = slot == null ? null : setsName(s, draft, slot, stage.groups);
  return sets ?? s.es('stepN', {'n': at + 1});
}

// ---- What is wrong ----

String faultText(Strings s, ProgramFault fault) => switch (fault) {
  ProgramFaultNoName() => s.es('fNoName'),
  ProgramFaultSameId() => s.es('fSameId'),
  ProgramFaultCount(:final part, :final most) => s.es(
    switch (part) {
      ProgramPartBlocks() => 'fBlocks',
      ProgramPartWeeks() => 'fWeeks',
      ProgramPartDays() => 'fDays',
      ProgramPartExercises() => 'fExercises',
      ProgramPartGroups() => 'fGroups',
      ProgramPartStages() => 'fStages',
      _ => 'fConditions',
    },
    {'n': most},
  ),
  ProgramFaultNoSuchLift() => s.es('fNoLift'),
  ProgramFaultNoSuchTrack() => s.es('fNoTrack'),
  ProgramFaultNoSuchStage() => s.es('fNoStage'),
  ProgramFaultCircle() => s.es('fCircle'),
  ProgramFaultNotAnOwnMax() => s.es('fNotOwnMax'),
  ProgramFaultPercentNeedsLift() => s.es('fPercentLift'),
  ProgramFaultWorkingWeightNeedsTrack() => s.es('fWorking'),
  ProgramFaultRuleNeedsTrack() => s.es('fRuleTrack'),
  ProgramFaultBackOffNeedsTopSet() => s.es('fBackOffTop'),
  ProgramFaultNoSets() => s.es('fNoSets'),
  ProgramFaultRest(:final most) => s.es('fRest', {'n': clock(most)}),
  ProgramFaultMinutes(:final most) => s.es('fMinutes', {'n': most}),
  ProgramFaultLongTier(:final most) => s.es('fTier', {'n': most}),
  ProgramFaultTooManySets(:final most) => s.es('fTooManySets', {'n': most}),
  ProgramFaultLonelySuperset(:final label) => s.es('fLonely', {'label': label}),
  ProgramFaultSets(:final most) => s.es('fSets', {'n': most}),
  ProgramFaultReps(:final most) => s.es('fReps', {'n': most}),
  ProgramFaultSeconds(:final most) => s.es('fSeconds', {'n': most}),
  ProgramFaultRepRange() => s.es('fRange'),
  ProgramFaultBackOffNotLighter() => s.es('fNotLighter'),
  ProgramFaultUntilNeedsRpe() => s.es('fUntil'),
  ProgramFaultDrops(:final most) => s.es('fDrops', {'n': most}),
  ProgramFaultDropNotLighter() => s.es('fDropLighter'),
  ProgramFaultPercent() => s.es('fPercent'),
  ProgramFaultWeight() => s.es('fWeight'),
  ProgramFaultRpe() => s.es('fRpe'),
  _ => s.es('fOther'),
};

/// Why a typed text cannot be read.
String textFaultText(Strings s, TextFault fault) => switch (fault) {
  TextFaultEmpty() => s.es('tEmpty'),
  TextFaultNoExercise() => s.es('tNoExercise'),
  TextFaultUnknownExercise(:final name) => s.es('tUnknown', {'word': name}),
  TextFaultNotSetsByReps(:final word) => s.es('tSets', {'word': word}),
  TextFaultNotReps(:final word) => s.es('tReps', {'word': word}),
  TextFaultNotALoad(:final word) => s.es('tLoad', {'word': word}),
  TextFaultNotAnRpe(:final word) => s.es('tRpe', {'word': word}),
  TextFaultNotADrop(:final word) => s.es('tDrop', {'word': word}),
  TextFaultOneTooMany(:final word) => s.es('tMore', {'word': word}),
  TextFaultGroup(:final problem) => faultText(s, problem),
  _ => s.es('fOther'),
};
