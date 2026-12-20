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

bool sameWeight(Weight a, Weight b) => a.unit == b.unit && (a.value - b.value).abs() < 0.005;

// ---- Time ----

const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _zhDays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
const _enMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

DateTime at(double ms) => DateTime.fromMillisecondsSinceEpoch(ms.round());

/// "Sat 20 Dec" or "12月20日 周六"; the year only when it is not this year.
String dateText(Strings s, double ms) {
  final day = at(ms);
  final thisYear = day.year == DateTime.now().year;
  if (s.zh) {
    final year = thisYear ? '' : '${day.year}年';
    return '$year${day.month}月${day.day}日 ${_zhDays[day.weekday - 1]}';
  }
  final year = thisYear ? '' : ' ${day.year}';
  return '${_enDays[day.weekday - 1]} ${day.day} ${_enMonths[day.month - 1]}$year';
}

String timeText(double ms) {
  final time = at(ms);
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

/// 75 seconds as "1:15", an hour and more as "1:02:05".
String clock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600, m = s % 3600 ~/ 60, rest = s % 60;
  final mm = h > 0 ? m.toString().padLeft(2, '0') : '$m';
  return '${h > 0 ? '$h:' : ''}$mm:${rest.toString().padLeft(2, '0')}';
}

int minutesBetween(double from, double to) => ((to - from) / 60000).round().clamp(1, 100000);

// ---- Sets ----

/// "5", "8–12", "5+" or "30 s": what the plan asks for.
String repsText(Reps reps) => switch (reps) {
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
      : repsText(planned.reps);
  final weight = set.aimWeight;
  return '$reps × ${weight == null ? s.t('yourWeight') : weightText(weight)}$rpe';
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

String kindText(Strings s, MaxKind kind) => kind is MaxKindOneRepMax ? s.t('oneRm') : s.t('tm');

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
        ? s.t('eMaxFirst', {'name': name, 'kind': kindText(s, kind), 'to': weightText(to)})
        : s.t('eMax', {
            'name': name,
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

String failureText(Strings s, Failure failure) => switch (failure) {
  FailureStorage() => s.t('errStorage'),
  FailureBadRequest() => s.t('errBadRequest'),
  _ => s.t('errBug'),
};
