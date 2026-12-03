// Engine goldens for the Rust parity test
// (next/crates/engine/tests/golden_parity.rs).
//
// Plays made-up athletes through every built-in plan with the 1.x engine and
// writes the input and output of each step as JSON. A variant of each plan
// turns on features no built-in plan uses (top-set back-off, fixed-base
// stages, drop sets). All data is synthetic: invented maxes and outcomes,
// never anyone's training log.
//
// Run: flutter test tool/parity/capture_engine_goldens_test.dart
// Output: $FITTIN_GOLDENS_DIR (default build/engine-goldens).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/seeds/built_in_seed_coordinator.dart';
import 'package:fittin_v2/src/data/seeds/seed_utils.dart';
import 'package:fittin_v2/src/domain/microcycle_schedule.dart';
import 'package:fittin_v2/src/domain/models/training_max.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/program_engine.dart';
import 'package:fittin_v2/src/domain/template_validation.dart';
import 'package:fittin_v2/src/domain/top_set_backoff.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bump when the file layout changes; the Rust test checks it.
const _format = 1;

/// Paths the made-up workouts must reach. Without them the Rust test would
/// pass without checking the code that matters most.
const _requiredCoverage = [
  'workout',
  'retestWeek',
  'stageChange',
  'loadIncrease',
  'loadDecrease',
  'weekAdvance',
  'missedReps',
  'skippedSet',
  'unfinishedSet',
  'substitution',
  'mixedMovements',
  'reorder',
  'skip',
  'topSetBackoff',
  'dropSets',
];

const _baseMaxesKg = {
  'squat': 140.0,
  'bench': 100.0,
  'deadlift': 180.0,
  'overhead_press': 62.5,
};

const _steady = _Athlete(
  name: 'steady',
  seed: 11,
  maxScale: 1.0,
  goodDayPercent: 85,
  skipSetPercent: 2,
  overrideLoads: false,
);

const _struggling = _Athlete(
  name: 'struggling',
  seed: 29,
  maxScale: 0.83,
  goodDayPercent: 45,
  skipSetPercent: 8,
  overrideLoads: true,
);

class _Athlete {
  const _Athlete({
    required this.name,
    required this.seed,
    required this.maxScale,
    required this.goodDayPercent,
    required this.skipSetPercent,
    required this.overrideLoads,
  });

  final String name;
  final int seed;
  final double maxScale;
  final int goodDayPercent;
  final int skipSetPercent;
  final bool overrideLoads;
}

class _Scenario {
  const _Scenario(
    this.id,
    this.template,
    this.athlete, {
    required this.builtIn,
  });

  final String id;
  final PlanTemplate template;
  final _Athlete athlete;
  final bool builtIn;
}

/// Deterministic, so every run writes identical files.
class _Rng {
  _Rng(int seed) : _state = seed & 0x7fffffff;

  int _state;

  int below(int n) {
    _state = (_state * 1103515245 + 12345) & 0x7fffffff;
    return _state % n;
  }

  bool chance(int percent) => below(100) < percent;
}

class _Coverage {
  final counts = <String, int>{};

  void hit(String key) => counts[key] = (counts[key] ?? 0) + 1;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('capture engine goldens for the Rust parity test', () async {
    final out = Directory(
      Platform.environment['FITTIN_GOLDENS_DIR'] ?? 'build/engine-goldens',
    );
    if (out.existsSync()) {
      out.deleteSync(recursive: true);
    }
    out.createSync(recursive: true);

    final coverage = _Coverage();
    final scenarios = <String>[];
    final templates = <PlanTemplate>[];
    for (final seed in builtInTemplateSeeds) {
      final template = await seed.loadTemplate();
      templates.add(template);
      for (final scenario in [
        _Scenario('${template.id}.steady', template, _steady, builtIn: true),
        _Scenario(
          '${template.id}.struggling',
          template,
          _struggling,
          builtIn: true,
        ),
        _Scenario(
          '${template.id}.variant',
          _variant(template),
          _steady,
          builtIn: false,
        ),
      ]) {
        final file = File('${out.path}/${scenario.id}.json');
        file.writeAsStringSync(jsonEncode(_play(scenario, coverage)));
        scenarios.add(scenario.id);
      }
    }

    final numbers = jsonEncode({'format': _format, 'cases': _numberCases()});
    File('${out.path}/numbers.json').writeAsStringSync(numbers);

    final validation = _validationCases(templates);
    final validationJson = jsonEncode({'format': _format, 'cases': validation});
    File('${out.path}/validation.json').writeAsStringSync(validationJson);

    final index = {
      'format': _format,
      'builtInTemplateIds': [
        for (final seed in builtInTemplateSeeds) seed.templateId,
      ],
      'scenarios': scenarios,
      'validationCases': validation.length,
      'coverage': coverage.counts,
    };
    const pretty = JsonEncoder.withIndent('  ');
    File('${out.path}/index.json').writeAsStringSync(pretty.convert(index));

    for (final key in _requiredCoverage) {
      expect(
        coverage.counts[key] ?? 0,
        greaterThan(0),
        reason: 'The made-up workouts never reached "$key".',
      );
    }
  });
}

Map<String, dynamic> _play(_Scenario scenario, _Coverage coverage) {
  final template = scenario.template;
  final athlete = scenario.athlete;
  final rng = _Rng(_hash(scenario.id, athlete.seed));
  final profile = TrainingMaxProfile({
    for (final key in _maxKeys(template))
      key: (_baseMaxesKg[key] ?? 80.0) * athlete.maxScale,
  });
  final overrides = <String, double>{
    if (athlete.overrideLoads)
      for (final workout in template.workouts)
        for (final exercise in workout.exercises)
          if (exercise.trainingMaxLift == null)
            exercise.id: 20 + 2.5 * rng.below(17),
  };
  var instance = StoredTrainingInstance(
    instanceId: 'parity-${scenario.id}',
    templateId: template.id,
    currentWorkoutIndex: 0,
    trainingMaxProfile: profile,
    engineState: buildInitialEngineState(template),
    states: buildStarterStatesForTemplate(
      template,
      trainingMaxProfile: profile,
      startingLoadOverridesKg: overrides,
    ),
  );

  final engine = ProgramEngineDispatcher.resolve(template.engineFamily);
  final steps = <Map<String, dynamic>>[];
  final stepCount = _stepCount(template);
  for (var step = 0; step < stepCount; step++) {
    final day = DateTime.utc(2026, 1, 1).add(Duration(days: step));

    // Sometimes the athlete trains another remaining day first.
    final remaining = _schedule(template, instance).remainingWorkoutIds;
    if (remaining.length > 1 && rng.chance(8)) {
      final pick = remaining[1 + rng.below(remaining.length - 1)];
      final before = instance;
      instance = instance.copyWith(
        engineState: reorderMicrocycleEngineState(
          template: template,
          instance: instance,
          nextWorkoutId: pick,
        ),
      );
      steps.add({
        'kind': 'reorder',
        'instance': _instanceJson(before),
        'workoutId': pick,
        'next': _instanceJson(instance),
      });
      coverage.hit('reorder');
    }

    // Sometimes the athlete skips the scheduled day.
    if (rng.chance(4)) {
      final before = instance;
      instance = skipScheduledWorkout(template: template, instance: instance);
      steps.add({
        'kind': 'skip',
        'instance': _instanceJson(before),
        'next': _instanceJson(instance),
      });
      coverage.hit('skip');
      continue;
    }

    final workoutId = _schedule(template, instance).currentWorkoutId;
    final workout = template.findWorkoutById(workoutId);
    final states = {for (final s in instance.states) s.exerciseId: s};
    final built = engine.buildSession(
      template: template,
      instance: instance,
      workout: workout,
      stateByExerciseId: states,
    );
    final prescribed = built.copyWith(
      prescription: _prescription(template, instance, workout),
    );
    final performed = _perform(prescribed, rng, athlete, day, coverage);
    final result = engine.conclude(
      template: template,
      instance: instance,
      session: performed,
      stateByExerciseId: states,
    );
    final next = instance.copyWith(
      currentWorkoutIndex: result.nextWorkoutIndex,
      states: result.updatedStates,
      engineState: normalizeMicrocycleAfterAdvance(
        template: template,
        nextWorkoutIndex: result.nextWorkoutIndex,
        engineState: result.updatedEngineState,
      ),
    );
    _countResult(coverage, template, instance, workout, performed, result);
    steps.add({
      'kind': 'workout',
      'instance': _instanceJson(instance),
      'workoutId': workout.id,
      'session': built.toJson(),
      'performed': performed.toJson(),
      'backoff': _backoffs(performed),
      'result': {
        'nextWorkoutIndex': result.nextWorkoutIndex,
        'updatedStates': [for (final s in result.updatedStates) s.toJson()],
        'logs': [for (final log in result.logs) log.toJson()],
        'updatedEngineState': result.updatedEngineState,
      },
      'next': _instanceJson(next),
    });
    instance = next;
  }

  return {
    'format': _format,
    'scenario': scenario.id,
    'builtIn': scenario.builtIn,
    'athlete': athlete.name,
    'template': jsonDecode(jsonEncode(template.toJson())),
    'steps': steps,
  };
}

int _hash(String text, int seed) {
  var hash = seed;
  for (final unit in text.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash;
}

MicrocycleSchedule _schedule(PlanTemplate t, StoredTrainingInstance i) =>
    resolveMicrocycleSchedule(template: t, instance: i);

/// Top-set back-off for every set, as the session screen would suggest it.
List<List<double?>> _backoffs(WorkoutSessionState session) => [
  for (final e in session.exercises)
    [for (var i = 0; i < e.sets.length; i++) backoffFor(session, e, i)],
];

/// Enough workouts to pass the end of a cycle (and the GZCLP retest week).
int _stepCount(PlanTemplate template) {
  final weeks =
      (template.engineConfig['cycleLengthWeeks'] as num?)?.toInt() ??
      template.workouts.first.exercises.first.stages.length;
  return template.workouts.length * (weeks.clamp(3, 14) + 2);
}

List<String> _maxKeys(PlanTemplate template) {
  final keys = {
    ...template.requiredTrainingMaxKeys,
    for (final workout in template.workouts)
      for (final exercise in workout.exercises)
        if (exercise.trainingMaxLift != null) exercise.trainingMaxLift!,
  };
  return keys.toList()..sort();
}

/// Turns on, in a copy of the plan, the features no built-in plan uses.
PlanTemplate _variant(PlanTemplate template) {
  final json = jsonDecode(jsonEncode(template.toJson())) as Map;
  json['id'] = '${template.id}~variant';
  for (final phase in json['phases'] as List) {
    for (final workout in (phase as Map)['workouts'] as List) {
      for (final exercise in (workout as Map)['exercises'] as List) {
        final stages = (exercise as Map)['stages'] as List;
        for (var i = 0; i < stages.length; i++) {
          final stage = stages[i] as Map;
          final config = Map.of((stage['engineConfig'] as Map?) ?? const {});
          config['topSetBackoff'] = '88-90/v1';
          if (i.isOdd) {
            config['loadSource'] = 'fixedBase';
          }
          stage['engineConfig'] = config;
          final sets = stage['sets'] as List;
          if (sets.isNotEmpty) {
            (sets.last as Map)['dropTargets'] = [
              {'id': 'drop-a', 'kg': 20.0, 'reps': 8},
              {'id': 'drop-b', 'kg': 12.5, 'reps': 12},
            ];
          }
        }
      }
    }
  }
  // A JSON round trip gives the typed maps fromJson expects.
  return PlanTemplate.fromJson(
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
  );
}

/// The plan snapshot the app saves in a session when it opens it.
Map<String, dynamic> _prescription(
  PlanTemplate template,
  StoredTrainingInstance instance,
  Workout workout,
) {
  return {
    'version': 1,
    'templateId': template.id,
    'templateName': template.name,
    'workout': jsonDecode(jsonEncode(workout.toJson())),
    'trainingMax': instance.trainingMaxProfile.toJson(),
    'bases': {for (final s in instance.states) s.exerciseId: s.baseWeight},
  };
}

Map<String, dynamic> _instanceJson(StoredTrainingInstance instance) => {
  'instanceId': instance.instanceId,
  'templateId': instance.templateId,
  'currentWorkoutIndex': instance.currentWorkoutIndex,
  'trainingMaxProfile': instance.trainingMaxProfile.toJson(),
  'engineState': instance.engineState,
  'states': [for (final s in instance.states) s.toJson()],
};

WorkoutSessionState _perform(
  WorkoutSessionState session,
  _Rng rng,
  _Athlete athlete,
  DateTime day,
  _Coverage coverage,
) {
  return session.copyWith(
    startedAt: day,
    exercises: [
      for (final exercise in session.exercises)
        _performExercise(exercise, rng, athlete, day, coverage),
    ],
  );
}

ExerciseSessionState _performExercise(
  ExerciseSessionState exercise,
  _Rng rng,
  _Athlete athlete,
  DateTime day,
  _Coverage coverage,
) {
  if (exercise.sets.isEmpty) {
    return exercise;
  }
  final goodDay = rng.chance(athlete.goodDayPercent);
  // From this set on the athlete records another movement (for example a
  // dumbbell press while the bench is taken), which splits the log.
  final switchAt = rng.chance(6)
      ? rng.below(exercise.sets.length)
      : exercise.sets.length;
  if (switchAt < exercise.sets.length) {
    coverage.hit('mixedMovements');
  }
  final sets = [
    for (var i = 0; i < exercise.sets.length; i++)
      _performSet(
        exercise.sets[i],
        exercise,
        index: i,
        otherMovement: i >= switchAt,
        goodDay: goodDay,
        rng: rng,
        athlete: athlete,
        day: day,
        coverage: coverage,
      ),
  ];
  if (rng.chance(4)) {
    coverage.hit('substitution');
    return exercise.copyWith(
      isSubstituted: true,
      originalExerciseId: exercise.exerciseId,
      exerciseId: 'parity_substitute_${exercise.exerciseId}',
      exerciseName: 'Substitute ${exercise.exerciseName}',
      sets: sets,
      currentSetIndex: sets.length - 1,
    );
  }
  return exercise.copyWith(sets: sets, currentSetIndex: sets.length - 1);
}

SessionSetState _performSet(
  SessionSetState set,
  ExerciseSessionState exercise, {
  required int index,
  required bool otherMovement,
  required bool goodDay,
  required _Rng rng,
  required _Athlete athlete,
  required DateTime day,
  required _Coverage coverage,
}) {
  final at = day.add(Duration(minutes: 3 * index));
  if (rng.chance(athlete.skipSetPercent)) {
    coverage.hit('skippedSet');
    return set.copyWith(isSkipped: true, isCompleted: false, recordedAt: at);
  }
  // Left open: neither ticked off nor marked as skipped.
  if (rng.chance(3)) {
    coverage.hit('unfinishedSet');
    return set.copyWith(isCompleted: false);
  }
  final missed = !goodDay && rng.chance(60);
  final reps = missed
      ? rng.below(set.targetReps < 1 ? 1 : set.targetReps)
      : set.targetReps + (set.isAmrap ? rng.below(6) : 0);
  if (reps < set.targetReps) {
    coverage.hit('missedReps');
  }
  var weight = set.targetWeight;
  if (rng.chance(10)) {
    weight += rng.chance(50) ? 2.5 : -2.5;
    if (weight < 0) {
      weight = 0;
    }
  }
  final rated = set.targetRpe != null || rng.chance(30);
  const outcomes = ['completed', 'failed', 'missed', 'partial', 'assisted'];
  return set.copyWith(
    completedReps: reps,
    weight: weight,
    completedRpe: rated ? 6 + rng.below(9) * 0.5 : null,
    effortSource: rated ? (rng.chance(80) ? 'self' : 'auto') : null,
    outcome: rng.chance(8) ? outcomes[rng.below(outcomes.length)] : null,
    repsInReserve: rng.chance(10) ? rng.below(4) : null,
    technicalStandard: rng.chance(8)
        ? 'not-met'
        : (rng.chance(10) ? 'met' : null),
    note: rng.chance(5) ? 'parity note $index' : null,
    recordedAt: at,
    dropActuals: [
      for (final d in set.dropTargets)
        DropSegment(
          d.id,
          d.kg,
          d.reps > 1 && rng.chance(30) ? d.reps - 1 : d.reps,
        ),
    ],
    performedExerciseId: otherMovement
        ? 'parity_alt_${exercise.exerciseId}'
        : null,
    performedExerciseName: otherMovement
        ? 'Alt ${exercise.exerciseName}'
        : null,
    performedUnit: otherMovement && rng.chance(50) ? 'lbs' : null,
    isCompleted: true,
  );
}

void _countResult(
  _Coverage coverage,
  PlanTemplate template,
  StoredTrainingInstance before,
  Workout workout,
  WorkoutSessionState performed,
  ProgramEngineResult result,
) {
  coverage.hit('workout');
  final isLinear = template.engineFamily != 'periodized_tm';
  final retest = isLinear
      ? LinearProgramEngine.scheduledRetestStage(template, before, workout)
      : null;
  if (retest != null) {
    coverage.hit('retestWeek');
  }
  final previous = {for (final s in before.states) s.exerciseId: s};
  for (final state in result.updatedStates) {
    final old = previous[state.exerciseId]!;
    if (state.currentStageId != old.currentStageId) {
      coverage.hit('stageChange');
    }
    if (state.baseWeight > old.baseWeight) {
      coverage.hit('loadIncrease');
    }
    if (state.baseWeight < old.baseWeight) {
      coverage.hit('loadDecrease');
    }
  }
  if (result.updatedEngineState['currentWeekIndex'] !=
      before.engineState['currentWeekIndex']) {
    coverage.hit('weekAdvance');
  }
  for (final exercise in performed.exercises) {
    for (var i = 0; i < exercise.sets.length; i++) {
      if (exercise.sets[i].dropTargets.isNotEmpty) {
        coverage.hit('dropSets');
      }
      if (backoffFor(performed, exercise, i) != null) {
        coverage.hit('topSetBackoff');
      }
    }
  }
}

/// One problem each, put into a copy of a built-in plan. The Rust validator
/// must report what 1.x reports (plan/tests/validation_parity.rs).
final _breakers = <String, void Function(Map<String, dynamic>)>{
  'blank template name': (t) => t['name'] = '   ',
  'unknown schedule mode': (t) => t['scheduleMode'] = 'weekly',
  'no phases': (t) => t['phases'] = [],
  'no workouts': (t) {
    for (final phase in t['phases'] as List) {
      (phase as Map<String, dynamic>)['workouts'] = [];
    }
  },
  'blank workout name': (t) => _workout(t)['name'] = ' ',
  'workout without exercises': (t) => _workout(t)['exercises'] = [],
  'blank exercise name': (t) => _exercise(t)['name'] = '',
  'unknown load unit': (t) => _exercise(t)['loadUnit'] = 'stone',
  'exercise without stages': (t) => _exercise(t)['stages'] = [],
  'blank stage name': (t) => _stage(t)['name'] = '',
  'stage without sets': (t) => _stage(t)['sets'] = [],
  'only warmup sets': (t) {
    for (final set in _stage(t)['sets'] as List) {
      final map = set as Map<String, dynamic>;
      map['kind'] = 'warmup';
      map['setType'] = 'warmup_set';
    }
  },
  'zero reps': (t) => _set(t)['targetReps'] = 0,
  'negative reps': (t) => _set(t)['targetReps'] = -3,
  'zero intensity': (t) => _set(t)['intensity'] = 0.0,
  'negative intensity': (t) => _set(t)['intensity'] = -0.5,
  'unknown role': (t) => _set(t)['kind'] = 'cooldown',
  'unknown set type': (t) => _set(t)['setType'] = 'giant_set',
  'warmup set typed as top set': (t) {
    _set(t)['kind'] = 'warmup';
    _set(t)['setType'] = 'top_set';
  },
  'working set typed as warmup': (t) {
    _set(t)['kind'] = 'working';
    _set(t)['setType'] = 'warmup_set';
  },
  'unknown action': (t) => _addRule(t, {'type': 'DELOAD'}),
  'jump to an unknown stage': (t) {
    _addRule(t, {'type': 'JUMP_TO_STAGE', 'targetStageId': 'nowhere'});
  },
  'jump without a target': (t) => _addRule(t, {'type': 'JUMP_TO_STAGE'}),
  'blank names fall back to ids': (t) {
    _exercise(t)['name'] = ' ';
    _stage(t)['name'] = '';
    _set(t)['targetReps'] = 0;
  },
  'several problems': (t) {
    _workout(t)['name'] = '';
    _set(t)['intensity'] = 0.0;
    _addRule(t, {'type': 'JUMP_TO_STAGE', 'targetStageId': 'nowhere'});
  },
  _smallestValidValues: (t) {
    _set(t)['targetReps'] = 1;
    _set(t)['intensity'] = 0.001;
  },
};

/// The only breaker that must leave the plan valid.
const _smallestValidValues = 'smallest valid values';

List<Map<String, dynamic>> _validationCases(List<PlanTemplate> templates) {
  final cases = <Map<String, dynamic>>[];
  for (final template in templates) {
    for (final breaker in _breakers.entries) {
      final json = jsonDecode(jsonEncode(template.toJson()));
      breaker.value(json as Map<String, dynamic>);
      final broken = PlanTemplate.fromJson(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      );
      final issues = TemplateValidation.validate(broken).issues;
      final name = '${template.id}: ${breaker.key}';
      expect(
        issues.isEmpty,
        breaker.key == _smallestValidValues,
        reason: '$name ${issues.map((i) => i.message).toList()}',
      );
      cases.add({
        'name': name,
        'template': json,
        'issues': [
          for (final issue in issues)
            {
              'message': issue.message,
              'workoutId': issue.workoutId,
              'exerciseId': issue.exerciseId,
              'stageId': issue.stageId,
            },
        ],
      });
    }
  }
  return cases;
}

Map<String, dynamic> _workout(Map<String, dynamic> template) {
  final phase = (template['phases'] as List).first as Map<String, dynamic>;
  return (phase['workouts'] as List).first as Map<String, dynamic>;
}

Map<String, dynamic> _exercise(Map<String, dynamic> template) =>
    (_workout(template)['exercises'] as List).first as Map<String, dynamic>;

Map<String, dynamic> _stage(Map<String, dynamic> template) =>
    (_exercise(template)['stages'] as List).first as Map<String, dynamic>;

Map<String, dynamic> _set(Map<String, dynamic> template) =>
    (_stage(template)['sets'] as List).first as Map<String, dynamic>;

void _addRule(Map<String, dynamic> template, Map<String, dynamic> action) {
  (_stage(template)['rules'] as List).add({
    'condition': 'on_success',
    'actions': [action],
  });
}

/// How 1.x prints doubles. The schedule token embeds `toString()` and
/// `toStringAsFixed(6)` text, so Rust must print every value the same way.
List<Map<String, dynamic>> _numberCases() {
  final rng = _Rng(7);
  final values = <double>[
    0.0,
    -0.0,
    0.1 + 0.2,
    102.5,
    1e-7,
    1e-6,
    9.999999e-7,
    2.5e-6,
    1e16,
    1e17,
    1.0700334270453363e18,
    123456789012345680000.0,
    1e21,
    1.5e21,
    math.pow(2, 53).toDouble() + 2,
    double.maxFinite,
    double.minPositive,
  ];
  for (var i = 0; i < 3000; i++) {
    final digits = rng.below(1000000007) / 1000000007 + 1;
    final scale = math.pow(10, rng.below(32) - 9).toDouble();
    values.add((rng.chance(30) ? -1 : 1) * digits * scale);
  }
  // Next to a power of two the gap to the double below is half the gap above.
  for (var k = -1074; k <= 1023; k++) {
    values.add(math.pow(2.0, k).toDouble());
  }
  for (var i = 0; i < 2000; i++) {
    // Multiples of 1/128 are where toStringAsFixed(6) can tie.
    values.add((rng.chance(30) ? -1 : 1) * rng.below(2000000) / 128);
  }
  return [
    for (final v in values)
      {'value': v, 'toString': v.toString(), 'fixed6': v.toStringAsFixed(6)},
  ];
}
