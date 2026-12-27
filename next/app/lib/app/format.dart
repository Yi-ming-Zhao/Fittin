/// Numbers, weights, dates and the sentences built from what the core sends.
library;

import '../bridge/core.dart';
import 'strings.dart';

/// Up to two decimals, without trailing zeros: 102.5, 1.25, 100.
String number(double value) {
  var text = value.toStringAsFixed(2);
  if (text.contains('.')) text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  return text == '-0' ? '0' : text;
}

/// One decimal: for a weight before rounding, "115.4".
String number1(double value) {
  var text = value.toStringAsFixed(1);
  if (text.endsWith('.0')) text = text.substring(0, text.length - 2);
  return text;
}

bool isKg(WeightUnit unit) => unit is WeightUnitKg;

/// A name the core sends as an id ("overhead_press") reads as "Overhead press". Other
/// names are kept as they are.
String liftName(String name) {
  if (!RegExp(r'^[a-z0-9_]+$').hasMatch(name)) return name;
  final words = name.replaceAll('_', ' ').trim();
  return words.isEmpty ? name : words[0].toUpperCase() + words.substring(1);
}

String unitText(WeightUnit unit) => isKg(unit) ? 'kg' : 'lb';

/// "102.5 kg", with a space that does not break.
String weightText(Weight weight) => '${number(weight.value)} ${unitText(weight.unit)}';

String weight1Text(Weight weight) => '${number1(weight.value)} ${unitText(weight.unit)}';

String percent(double share) => number1(share * 100);

/// "+2.5 kg", "−5 kg", "±0 kg".
String signedWeight(double value, WeightUnit unit) {
  final sign = value > 0.0001
      ? '+'
      : value < -0.0001
      ? '−'
      : '±';
  return '$sign${number(value.abs())} ${unitText(unit)}';
}

/// An estimated max as it is shown: to the nearest 0.5 kg or 1 lb, since the estimate is
/// not better than that. Also for a change of one. Weights really lifted stay exact.
Weight roundEstimate(Weight e1rm) {
  final step = isKg(e1rm.unit) ? 0.5 : 1.0;
  return Weight(value: (e1rm.value / step).round() * step, unit: e1rm.unit);
}

/// "152.5": [roundEstimate] without its unit.
String estimateNumber(Weight e1rm) => number(roundEstimate(e1rm).value);

/// "152.5 kg": [roundEstimate] with its unit.
String estimateText(Weight e1rm) => weightText(roundEstimate(e1rm));

bool sameWeight(Weight a, Weight b) => a.unit == b.unit && (a.value - b.value).abs() < 0.005;

// ---- Time ----

const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _zhDays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
const _enMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec', //
];

const _enLongDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday', //
];
const _enLongMonths = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

DateTime at(double ms) => DateTime.fromMillisecondsSinceEpoch(ms.round());

/// "Sat, 20 Dec" or "12月20日 周六"; the year only when it is not this year.
String dateText(Strings s, double ms) {
  final day = at(ms);
  final thisYear = day.year == DateTime.now().year;
  if (s.zh) {
    final year = thisYear ? '' : '${day.year}年';
    return '$year${day.month}月${day.day}日 ${_zhDays[day.weekday - 1]}';
  }
  final year = thisYear ? '' : ' ${day.year}';
  return '${_enDays[day.weekday - 1]}, ${day.day} ${_enMonths[day.month - 1]}$year';
}

/// The date in full, for Today: "Sunday, 21 December" or "12月21日 周日".
String longDateText(Strings s, DateTime day) => s.zh
    ? '${day.month}月${day.day}日 ${_zhDays[day.weekday - 1]}'
    : '${_enLongDays[day.weekday - 1]}, ${day.day} ${_enLongMonths[day.month - 1]}';

/// "December 2026" or "2026年12月".
String monthText(Strings s, int year, int month) =>
    s.zh ? '$year年$month月' : '${_enLongMonths[month - 1]} $year';

/// "Sun" or "周日".
String weekdayText(Strings s, DateTime day) => (s.zh ? _zhDays : _enDays)[day.weekday - 1];

/// "21 Dec" or "12月21日".
String shortDateText(Strings s, DateTime day) =>
    s.zh ? '${day.month}月${day.day}日' : '${day.day} ${_enMonths[day.month - 1]}';

String timeText(double ms) {
  final time = at(ms);
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

/// The title of a workout: its day, or "Your own workout".
String workoutTitle(Strings s, String title) => title.isEmpty ? s.t('ownWorkout') : title;

/// 75 seconds as "1:15", an hour and more as "1:02:05".
String clock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600, m = s % 3600 ~/ 60, rest = s % 60;
  final mm = h > 0 ? m.toString().padLeft(2, '0') : '$m';
  return '${h > 0 ? '$h:' : ''}$mm:${rest.toString().padLeft(2, '0')}';
}

/// The length of a finished workout, always in minutes: "52 min", "72 min". `h:mm:ss` is
/// for clocks that run.
String durationText(Strings s, double ms) =>
    s.t('minN', {'n': (ms / 60000).round().clamp(1, 100000)});

/// A volume in tonnes from 1,000 kg on ("8.4 t"), else "640 kg"; pounds as "18.5k lb".
String volumeText(Weight volume) {
  final kg = isKg(volume.unit);
  if (volume.value < 1000) return '${volume.value.round()} ${kg ? 'kg' : 'lb'}';
  final thousands = volume.value / 1000;
  final text = thousands >= 100 ? '${thousands.round()}' : number1(thousands);
  return kg ? '$text t' : '${text}k lb';
}

/// "120 × 5": a done set in a list, where the unit is known; "BW × 8" without a weight.
String shortSet(Strings s, DoneSet done) => shortSets(s, [done]).single;

/// Done sets in few characters, one text per weight in the order they were done:
/// "140 × 1", "110 × 5, 5, 4".
List<String> shortSets(Strings s, List<DoneSet> sets) {
  final groups = <(Weight?, List<int>)>[];
  for (final set in sets) {
    final weight = set.weight, last = groups.lastOrNull?.$1;
    final same =
        groups.isNotEmpty &&
        (weight == null || last == null ? weight == last : sameWeight(weight, last));
    if (!same) groups.add((weight, []));
    groups.last.$2.add(set.reps);
  }
  return [
    for (final (weight, reps) in groups)
      '${weight == null ? (s.zh ? '自重' : 'BW') : number(weight.value)} × ${reps.join(', ')}',
  ];
}

int minutesBetween(double from, double to) => ((to - from) / 60000).round().clamp(1, 100000);

// ---- Sets ----

/// "5", "8–12", "5+" or "30 s": what the plan asks for.
///
/// As many as possible without a least number is "max", the same words everywhere. In a row
/// of sets where only the last is open ([afterFixed]) it keeps its number: "5/3/1+".
String repsText(Strings s, Reps reps, {bool afterFixed = false}) => switch (reps) {
  RepsAmrap(:final min) when min <= 1 && !afterFixed => s.t('maxReps'),
  RepsFixed(:final reps) => '$reps',
  RepsRange(:final min, :final max) => '$min–$max',
  RepsAmrap(:final min) => '$min+',
  RepsSeconds(:final seconds) => '$seconds s',
  _ => '?',
};

bool isTimed(SetView set) => set.planned?.reps is RepsSeconds;

/// The fewest reps that count as done as planned, when the plan names one.
int? minReps(Reps? reps) => switch (reps) {
  RepsFixed(:final reps) => reps,
  RepsRange(:final min) => min,
  RepsAmrap(:final min) => min,
  _ => null,
};

/// The weight of a planned target, when it has one.
Weight? targetWeight(Target? target) => target is TargetLoad ? target.value.weight : null;

/// "5 × 100 kg @8", "8–12 × your weight", "30 s": what the lifter means to do.
String aimText(Strings s, SetView set) {
  final planned = set.planned;
  final rpe = planned?.rpe == null ? '' : ' @${number(planned!.rpe!)}';
  if (isTimed(set)) {
    final seconds = set.aimReps ?? (planned!.reps as RepsSeconds).seconds;
    final weight = set.aimWeight;
    return '$seconds s${weight == null ? '' : ' × ${weightText(weight)}'}';
  }
  final reps = set.aimReps != null
      ? '${set.aimReps}'
      : planned == null
      ? '–'
      : repsText(s, planned.reps);
  final weight = set.aimWeight;
  return '$reps × ${weight == null ? s.t('yourWeight') : weightText(weight)}$rpe';
}

/// What the plan asked for when the workout began, for a set that went another way. Empty for
/// one that was done as planned, and for one the plan does not know.
String otherPlanText(Strings s, SetView set) {
  final planned = set.planned, done = set.done;
  if (planned == null || done == null) return '';
  final weight = targetWeight(planned.target);
  final same = weight == null || done.weight != null && sameWeight(weight, done.weight!);
  final reps = switch (planned.reps) {
    RepsFixed(:final reps) => done.reps == reps,
    RepsRange(:final min, :final max) => done.reps >= min && done.reps <= max,
    RepsAmrap(:final min) => done.reps >= min,
    RepsSeconds(:final seconds) => done.reps >= seconds,
    _ => true,
  };
  if (same && reps) return '';
  final rpe = planned.rpe == null ? '' : ' @${number(planned.rpe!)}';
  final load = weight == null ? '' : ' × ${weightText(weight)}';
  return s.t('planWas', {'plan': '${repsText(s, planned.reps)}$load$rpe'});
}

/// "5 × 100 kg @8", "8 reps", "30 s".
String doneText(Strings s, DoneSet done, {bool timed = false}) {
  final rpe = done.rpe == null ? '' : ' @${number(done.rpe!)}';
  final weight = done.weight;
  if (timed) return '${done.reps} s${weight == null ? '' : ' × ${weightText(weight)}'}$rpe';
  if (weight == null) return '${s.t('repsN', {'n': done.reps})}$rpe';
  return '${done.reps} × ${weightText(weight)}$rpe';
}

/// "100 × 5, 5, 4 @8, 90 × 8": done sets, grouped by weight.
String lastTimeText(Strings s, List<DoneSet> sets) {
  final groups = <({Weight? weight, List<int> reps, double? rpe})>[];
  for (final set in sets) {
    final last = groups.isEmpty ? null : groups.last;
    final same =
        last != null &&
        ((last.weight == null && set.weight == null) ||
            (last.weight != null && set.weight != null && sameWeight(last.weight!, set.weight!)));
    if (same) {
      groups[groups.length - 1] = (
        weight: last.weight,
        reps: [...last.reps, set.reps],
        rpe: set.rpe,
      );
    } else {
      groups.add((weight: set.weight, reps: [set.reps], rpe: set.rpe));
    }
  }
  return groups
      .map((group) {
        final weight = group.weight == null ? '' : '${weightText(group.weight!)} × ';
        final rpe = group.rpe == null ? '' : ' @${number(group.rpe!)}';
        return '$weight${group.reps.join(', ')}$rpe';
      })
      .join(', ');
}

/// The lifter did fewer reps than the plan asks for.
bool missed(SetView set) {
  final done = set.done;
  final least = minReps(set.planned?.reps);
  return done != null && least != null && !isTimed(set) && done.reps < least;
}

// ---- Why a weight ----

/// "81% of 142.5 kg training max = 115.4 kg, loaded as 115 kg".
String whyText(Strings s, Load load) {
  final same = sameWeight(load.exact, load.weight);
  String pick(String key) => same ? '${key}Same' : key;
  final values = <String, Object?>{'w': weightText(load.weight), 'raw': weight1Text(load.exact)};
  final why = load.why;
  return switch (why) {
    WhyFixed() => s.t('whyFixed'),
    WhyPercentOfOneRepMax(:final share, :final max) => s.t(pick('whyPctOne'), {
      ...values,
      'pct': percent(share),
      'max': weightText(max),
    }),
    WhyPercentOfTrainingMax(:final share, :final max) => s.t(pick('whyPctTm'), {
      ...values,
      'pct': percent(share),
      'max': weightText(max),
    }),
    WhyRpe(:final reps, :final rpe, :final share, :final max) => s.t(pick('whyRpe'), {
      ...values,
      'reps': reps,
      'rpe': number(rpe),
      'pct': percent(share),
      'max': weightText(max),
    }),
    WhyPercentOfTopSet(:final share, :final topSet) => s.t(pick('whyTop'), {
      ...values,
      'pct': percent(share),
      'base': weightText(topSet),
    }),
    WhyStep(:final last, :final by, :final heavier) => s.t(pick(heavier ? 'whyUp' : 'whyDown'), {
      ...values,
      'last': weightText(last),
      'by': weightText(by),
    }),
    WhyPercentOfWorking(:final share, :final working) => s.t(pick('whyWorking'), {
      ...values,
      'pct': percent(share),
      'base': weightText(working),
    }),
    _ => '',
  };
}

/// What to say about a target without a weight.
String targetHint(Strings s, Target? target) => switch (target) {
  TargetMissing(what: MissingMax()) => s.t('whyNeedMax'),
  TargetMissing(what: MissingWorkingWeight()) => s.t('whyNeedWorking'),
  TargetMissing(what: MissingTopSet()) => s.t('whyNeedTop'),
  _ => s.t('whyChoice'),
};

/// "Each side: 20 · 20 · 2.5", "Empty bar".
String platesText(Strings s, Plates plates) {
  final list = <String>[];
  for (final plate in plates.perSide) {
    for (var i = 0; i < plate.count; i++) {
      list.add(number(plate.plate.value));
    }
  }
  if (list.isEmpty) return s.t('emptyBar');
  final joined = list.length > 8 ? _compact(plates) : list.join(' · ');
  return s.t(plates.bothSides ? 'perSide' : 'onePlace', {'list': joined});
}

String _compact(Plates plates) => plates.perSide
    .map((p) => p.count == 1 ? number(p.plate.value) : '${p.count}×${number(p.plate.value)}')
    .join(' · ');

double sideTotal(Plates plates) =>
    plates.perSide.fold(0.0, (sum, plate) => sum + plate.plate.value * plate.count);

// ---- Maxes and what the program did ----

/// The strings of a kind of max: its name in a sentence, and its help.
String kindKey(MaxKind kind) => switch (kind) {
  MaxKindTrainingMax() => 'tm',
  MaxKindOneRepMax() => 'oneRm',
  MaxKindFiveRepMax() => 'fiveRm',
  // The generated classes are not sealed, so a new kind lands here: test/kinds_test.dart
  // fails until it has words of its own.
  _ => 'maxOther',
};

String backupWhyKey(BackupWhy why) => switch (why) {
  BackupWhyDaily() => 'bkDaily',
  BackupWhyAsked() => 'bkAsked',
  BackupWhyBeforeUpdate() => 'bkUpdate',
  BackupWhyBeforeRestore() => 'bkRestore',
  _ => 'backups',
};

String kindText(Strings s, MaxKind kind) => s.t(kindKey(kind));

String kindHelp(Strings s, MaxKind kind) => s.t('${kindKey(kind)}Help');

/// "Raise the bench training max by 2.5 kg?"
String proposalQuestion(Strings s, ProposalView proposal) {
  final up = proposal.add.value >= 0;
  return s.t(up ? 'propQUp' : 'propQDown', {
    'lift': liftName(proposal.lift),
    'kind': kindText(s, proposal.kind),
    'd': weightText(Weight(value: proposal.add.value.abs(), unit: proposal.add.unit)),
  });
}

String? proposalFromTo(Strings s, ProposalView proposal) {
  final from = proposal.from, to = proposal.to;
  if (from == null || to == null) return null;
  return s.t('propFromTo', {'from': weightText(from), 'to': weightText(to)});
}

/// One line of "What the program does with this". Null for a question: it is shown as
/// a card of its own.
String? effectText(Strings s, Effect effect) => switch (effect) {
  EffectWorking(:final name, :final from, :final to) =>
    from == null
        ? s.t('eWorkingFirst', {'name': name, 'to': weightText(to)})
        : from.unit == to.unit && sameWeight(from, to)
        ? s.t('eWorkingSame', {'name': name, 'to': weightText(to)})
        : from.unit == to.unit
        ? s.t('eWorking', {
            'name': name,
            'to': weightText(to),
            'd': signedWeight(to.value - from.value, to.unit),
          })
        : s.t('eStage', {'name': name, 'from': weightText(from), 'to': weightText(to)}),
  EffectStage(:final name, :final from, :final to) => s.t('eStage', {
    'name': name,
    'from': from,
    'to': to,
  }),
  EffectMax(:final name, :final kind, :final from, :final to) =>
    from == null
        ? s.t('eMaxFirst', {
            'name': liftName(name),
            'kind': kindText(s, kind),
            'to': weightText(to),
          })
        : s.t('eMax', {
            'name': liftName(name),
            'kind': kindText(s, kind),
            'from': weightText(from),
            'to': weightText(to),
          }),
  EffectWeekDone() => s.t('eWeekDone'),
  EffectProgramDone() => s.t('eProgramDone'),
  _ => null,
};

/// The effect moves something up: shown with an arrow.
bool effectUp(Effect effect) => switch (effect) {
  EffectWorking(:final from, :final to) => from == null || to.value > from.value + 0.001,
  EffectMax(:final from, :final to) => from == null || to.value > from.value + 0.001,
  EffectStage() => true,
  _ => false,
};

/// "week 2", or "block 2, week 1" when the block differs too.
String placeText(Strings s, PlaceView place, {required bool withBlock}) => withBlock
    ? s.t('placeBlockWeek', {'b': place.block + 1, 'w': place.week + 1})
    : s.t('placeWeek', {'w': place.week + 1});

/// One line of "This would change" for a correction of a finished workout.
String differenceText(Strings s, Difference difference) => switch (difference) {
  DifferenceWorking(:final name, :final from, :final to) => s.t('dWorking', {
    'name': name,
    'from': from == null ? s.t('dOpen') : weightText(from),
    'to': to == null ? s.t('dOpen') : weightText(to),
  }),
  DifferenceStage(:final name, :final from, :final to) => s.t('dStage', {
    'name': name,
    'from': from,
    'to': to,
  }),
  DifferenceMax(:final name, :final kind, :final from, :final to) => s.t('dMax', {
    'name': liftName(name),
    'kind': kindText(s, kind),
    'from': from == null ? s.t('dNone') : weightText(from),
    'to': to == null ? s.t('dNone') : weightText(to),
  }),
  DifferencePlace(:final from, :final to) => _placeDifference(s, from, to),
  DifferenceAsked(:final value) => s.t('dAsked', {'q': proposalQuestion(s, value)}),
  DifferenceNotAsked(:final value) => s.t('dNotAsked', {'q': proposalQuestion(s, value)}),
  _ => s.t('dOther'),
};

String _placeDifference(Strings s, PlaceView from, PlaceView to) {
  if (from.finished != to.finished) return s.t(to.finished ? 'dOver' : 'dNotOver');
  final sameWeek = from.round == to.round && from.block == to.block && from.week == to.week;
  if (sameWeek) {
    String days(List<int> done) =>
        done.isEmpty ? s.t('dNone') : (done.toList()..sort()).map((d) => '${d + 1}').join(', ');
    return s.t('dDays', {'from': days(from.doneDays), 'to': days(to.doneDays)});
  }
  final withBlock = from.block != to.block || from.round != to.round;
  final earlier = to.round != from.round
      ? to.round < from.round
      : to.block != from.block
      ? to.block < from.block
      : to.week < from.week;
  return s.t(earlier ? 'dBack' : 'dOn', {
    'to': placeText(s, to, withBlock: withBlock),
    'now': placeText(s, from, withBlock: withBlock),
  });
}

/// "3x5+" reads as "3 × 5+".
String stageText(String name) =>
    name.replaceAllMapped(RegExp(r'(\d)\s*[x×]\s*(\d)'), (m) => '${m[1]} × ${m[2]}');

String failureText(Strings s, Failure failure) => switch (failure) {
  FailureStorage() => s.t('errStorage'),
  FailureBadRequest() => s.t('errBadRequest'),
  _ => s.t('errBug'),
};
