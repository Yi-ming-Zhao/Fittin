import 'package:freezed_annotation/freezed_annotation.dart';

part 'training_plan.freezed.dart';
part 'training_plan.g.dart';

abstract final class PlanScheduleModes {
  static const legacy = 'legacy';
  static const linear = 'linear';
  static const periodized = 'periodized';
  static const supported = {legacy, linear, periodized};
}

abstract final class SetKinds {
  static const warmup = 'warmup';
  static const working = 'working';
}

abstract final class SetTypes {
  static const straightSet = 'straight_set';
  static const topSet = 'top_set';
  static const backoffSet = 'backoff_set';
  static const amrapSet = 'amrap_set';
  static const warmupSet = 'warmup_set';
  static const supported = {
    straightSet,
    topSet,
    backoffSet,
    amrapSet,
    warmupSet,
  };
}

abstract final class LoadUnits {
  static const kg = 'kg';
  static const lbs = 'lbs';
  static const bodyweight = 'bodyweight';
  static const cableStack = 'cable_stack';
  static const percent1rm = 'percent_1rm';
  static const supported = {kg, lbs, bodyweight, cableStack, percent1rm};
}

abstract final class EquipmentTypes {
  static const general = 'general';
  static const barbell = 'barbell';
  static const dumbbell = 'dumbbell';
  static const machine = 'machine';
  static const cable = 'cable';
  static const bodyweight = 'bodyweight';
  static const supported = {
    general,
    barbell,
    dumbbell,
    machine,
    cable,
    bodyweight,
  };
}

@freezed
class PlanTemplate with _$PlanTemplate {
  const factory PlanTemplate({
    required String id,
    required String name,
    required String description,
    @Default(<String, String>{}) Map<String, String> localizedName,
    @Default(<String, String>{}) Map<String, String> localizedDescription,
    @Default('legacy') String engineFamily,
    @Default(PlanScheduleModes.legacy) String scheduleMode,
    @Default([]) List<String> requiredTrainingMaxKeys,
    @Default(<String, dynamic>{}) Map<String, dynamic> engineConfig,
    required List<Phase> phases,
  }) = _PlanTemplate;

  factory PlanTemplate.fromJson(Map<String, dynamic> json) =>
      _$PlanTemplateFromJson(json);
}

@freezed
class Phase with _$Phase {
  const factory Phase({
    required String id,
    required String name,
    required List<Workout> workouts,
  }) = _Phase;

  factory Phase.fromJson(Map<String, dynamic> json) => _$PhaseFromJson(json);
}

@freezed
class Workout with _$Workout {
  const factory Workout({
    required String id,
    required String name,
    @Default(<String, String>{}) Map<String, String> localizedName,
    @Default('') String dayLabel,
    @Default(<String, String>{}) Map<String, String> localizedDayLabel,
    @Default(45) int estimatedDurationMinutes,
    required List<Exercise> exercises,
  }) = _Workout;

  factory Workout.fromJson(Map<String, dynamic> json) =>
      _$WorkoutFromJson(json);
}

@freezed
class Exercise with _$Exercise {
  const factory Exercise({
    required String id,
    required String exerciseId, // global ID like 'squat', 'bench_press'
    required String name,
    @Default(<String, String>{}) Map<String, String> localizedName,
    @Default(0) double initialBaseWeight,
    @Default('T2') String tier,
    @Default(120) int restSeconds,
    String? trainingMaxLift,
    @Default(1.0) double trainingMaxMultiplier,
    @Default(2.5) double roundingIncrement,
    @Default(LoadUnits.kg) String loadUnit,
    @Default(EquipmentTypes.general) String equipmentType,
    @Default(<String, dynamic>{}) Map<String, dynamic> engineConfig,
    required List<SetScheme>
    stages, // Progression stages e.g. Stage 1: 5x3, Stage 2: 6x2
  }) = _Exercise;

  factory Exercise.fromJson(Map<String, dynamic> json) =>
      _$ExerciseFromJson(json);
}

@freezed
class SetScheme with _$SetScheme {
  const factory SetScheme({
    required String id,
    required String name,
    @Default(1.0) double basePercent,
    @Default(0) int order,
    @Default(<String, dynamic>{}) Map<String, dynamic> engineConfig,
    required List<SetDefinition> sets,
    required List<ProgressionRule> rules,
  }) = _SetScheme;

  factory SetScheme.fromJson(Map<String, dynamic> json) =>
      _$SetSchemeFromJson(json);
}

@freezed
class SetDefinition with _$SetDefinition {
  const factory SetDefinition({
    required int targetReps,
    required double intensity, // multiplier of TM or base weight e.g. 0.85
    double? targetRpe,
    // Freezed forwards this conversion to the generated JSON field.
    // ignore: invalid_annotation_target
    @JsonKey(fromJson: decodeDropSegments, toJson: encodeDropSegments)
    @Default([])
    List<DropSegment> dropTargets,
    @Default(false) bool isAmrap,
    @Default(SetKinds.working) String kind,
    @Default('') String setType,
  }) = _SetDefinition;

  factory SetDefinition.fromJson(Map<String, dynamic> json) =>
      _$SetDefinitionFromJson(json);
}

/// One continuation of the parent set, not a separate work set. Inputs are
List<DropSegment> decodeDropSegments(List<dynamic>? items) {
  if (items == null) return const [];
  if (items.length > 20) throw const FormatException('Too many segments');
  final ids = <String>{}, out = <DropSegment>[];
  for (final item in items) {
    final segment = DropSegment.fromJson(
      Map<String, dynamic>.from(item as Map),
    );
    if (!ids.add(segment.id)) throw const FormatException('Duplicate segment');
    out.add(segment);
  }
  return out;
}

List<Map<String, dynamic>> encodeDropSegments(List<DropSegment> items) => [
  for (final s in items) s.toJson(),
];

/// One continuation of the parent set, not a separate work set. Inputs are
/// kilograms, never the current display unit. IDs are local to a parent set.
class DropSegment {
  DropSegment(this.id, this.kg, this.reps) {
    if (id.isEmpty ||
        id.length > 128 ||
        !kg.isFinite ||
        kg <= 0 ||
        kg > 2000 ||
        reps < 1 ||
        reps > 999) {
      throw const FormatException('Invalid set segment');
    }
  }
  final String id;
  final double kg;
  final int reps;
  Map<String, dynamic> toJson() => {'id': id, 'kg': kg, 'reps': reps};
  factory DropSegment.fromJson(Map<String, dynamic> j) => DropSegment(
    j['id'] as String,
    (j['kg'] as num).toDouble(),
    j['reps'] as int,
  );
  @override
  bool operator ==(Object other) =>
      other is DropSegment &&
      id == other.id &&
      kg == other.kg &&
      reps == other.reps;
  @override
  int get hashCode => Object.hash(id, kg, reps);
}

@freezed
class ProgressionRule with _$ProgressionRule {
  const factory ProgressionRule({
    required String condition, // e.g. '${failed_sets} == 0'
    required List<RuleAction> actions,
  }) = _ProgressionRule;

  factory ProgressionRule.fromJson(Map<String, dynamic> json) =>
      _$ProgressionRuleFromJson(json);
}

@freezed
class RuleAction with _$RuleAction {
  const factory RuleAction({
    required String
    type, // 'ADD_WEIGHT', 'JUMP_TO_STAGE', 'STAY_STAGE', 'MULTIPLY_WEIGHT'
    double? amount, // amount to add
    double? multiplier, // multiplier
    String? targetStageId, // target scheme id
  }) = _RuleAction;

  factory RuleAction.fromJson(Map<String, dynamic> json) =>
      _$RuleActionFromJson(json);
}

extension PlanTemplateLookup on PlanTemplate {
  List<Workout> get workouts => [for (final phase in phases) ...phase.workouts];

  Workout workoutByIndex(int index) {
    final allWorkouts = workouts;
    if (allWorkouts.isEmpty) {
      throw StateError('PlanTemplate does not contain any workouts.');
    }
    return allWorkouts[index % allWorkouts.length];
  }

  Workout findWorkoutById(String workoutId) {
    return workouts.firstWhere(
      (workout) => workout.id == workoutId,
      orElse: () => throw StateError('Workout not found: $workoutId'),
    );
  }

  Exercise findExerciseById(String exerciseId) {
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        if (exercise.id == exerciseId) {
          return exercise;
        }
      }
    }
    throw StateError('Exercise not found: $exerciseId');
  }

  int indexOfWorkout(String workoutId) {
    final index = workouts.indexWhere((workout) => workout.id == workoutId);
    if (index == -1) {
      throw StateError('Workout not found: $workoutId');
    }
    return index;
  }

  int workoutsPerCycleWeek() {
    final phase = phases.firstWhere(
      (candidate) => candidate.workouts.isNotEmpty,
      orElse: () =>
          throw StateError('PlanTemplate does not contain any workouts.'),
    );
    return phase.workouts.length;
  }
}

extension LocalizedPlanTemplateLookup on PlanTemplate {
  String displayName(String localeCode) => localizedName[localeCode] ?? name;

  String displayDescription(String localeCode) =>
      localizedDescription[localeCode] ?? description;
}

extension PlanTemplateEditorLookup on PlanTemplate {
  bool get usesFiveRepMax => engineConfig['strengthBasis'] == 'fiveRepMax';

  String get resolvedScheduleMode {
    if (scheduleMode != PlanScheduleModes.legacy) {
      return scheduleMode;
    }
    return engineFamily == 'periodized_tm'
        ? PlanScheduleModes.periodized
        : PlanScheduleModes.linear;
  }

  bool get isPeriodized => resolvedScheduleMode == PlanScheduleModes.periodized;
  bool get isLinear => resolvedScheduleMode == PlanScheduleModes.linear;
}

extension LocalizedWorkoutLookup on Workout {
  String displayName(String localeCode) => localizedName[localeCode] ?? name;

  String displayDayLabel(String localeCode) =>
      localizedDayLabel[localeCode] ?? dayLabel;
}

extension LocalizedExerciseLookup on Exercise {
  String displayName(String localeCode) => localizedName[localeCode] ?? name;
}

extension ExerciseLookup on Exercise {
  SetScheme stageById(String stageId) {
    return stages.firstWhere(
      (stage) => stage.id == stageId,
      orElse: () => stages.first,
    );
  }

  bool get usesPercent1rm => loadUnit == LoadUnits.percent1rm;

  bool get isBarbell {
    if (equipmentType == EquipmentTypes.barbell) {
      return true;
    }
    if (equipmentType != EquipmentTypes.general) {
      return false;
    }
    final descriptor = '${exerciseId.toLowerCase()} ${name.toLowerCase()}';
    if (descriptor.contains('dumbbell') ||
        descriptor.contains('machine') ||
        descriptor.contains('cable') ||
        descriptor.contains('pulldown')) {
      return false;
    }
    const knownBarbellPatterns = [
      'barbell',
      'bench_press',
      'close_grip_bench_press',
      'pause_bench_press',
      'slingshot_bench_press',
      'overhead_press',
      'push_press',
      'deadlift',
      'squat',
      'front_squat',
      'rdl',
      'romanian_deadlift',
      'good_morning',
      'barbell_row',
    ];
    return knownBarbellPatterns.any(descriptor.contains);
  }
}

extension SetDefinitionLookup on SetDefinition {
  String get resolvedSetType {
    if (setType.isNotEmpty) {
      return setType;
    }
    if (kind == SetKinds.warmup) {
      return SetTypes.warmupSet;
    }
    if (isAmrap) {
      return SetTypes.amrapSet;
    }
    return SetTypes.straightSet;
  }
}
