import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';

part 'training_state.freezed.dart';
part 'training_state.g.dart';

@freezed
class TrainingState with _$TrainingState {
  const factory TrainingState({
    required String workoutId,
    required String exerciseId,
    required String exerciseName,
    required double baseWeight,
    required String currentStageId,
    @Default([]) List<String> history,
  }) = _TrainingState;

  factory TrainingState.fromJson(Map<String, dynamic> json) =>
      _$TrainingStateFromJson(json);
}

@freezed
class SessionSetState with _$SessionSetState {
  const factory SessionSetState({
    required String id,
    required String role,
    required int targetReps,
    required int completedReps,
    required double targetWeight,
    required double weight,
    double? targetRpe,
    double? completedRpe,
    // Freezed forwards this conversion to the generated JSON field.
    // ignore: invalid_annotation_target
    @JsonKey(fromJson: decodeDropSegments, toJson: encodeDropSegments)
    @Default([])
    List<DropSegment> dropTargets,
    // Freezed forwards this conversion to the generated JSON field.
    // ignore: invalid_annotation_target
    @JsonKey(fromJson: decodeDropSegments, toJson: encodeDropSegments)
    @Default([])
    List<DropSegment> dropActuals,
    String? effortSource,
    String? outcome,
    int? repsInReserve,
    String? technicalStandard,
    String? note,
    DateTime? recordedAt,
    @Default('') String equipmentContext,
    String? performedExerciseId,
    String? performedExerciseName,
    String? performedUnit,
    @Default(false) bool isAmrap,
    @Default(false) bool isCompleted,
    @Default(false) bool isSkipped,
  }) = _SessionSetState;

  factory SessionSetState.fromJson(Map<String, dynamic> json) =>
      _$SessionSetStateFromJson(json);
}

@freezed
class ExerciseSessionState with _$ExerciseSessionState {
  const factory ExerciseSessionState({
    required String id,
    required String exerciseId,
    required String exerciseName,
    required String tier,
    required int restSeconds,
    required String stageId,
    @Default(LoadUnits.kg) String displayLoadUnit,
    @Default(false) bool showsPlateBreakdown,
    @Default(false) bool isSubstituted,
    String? originalExerciseId,
    @Default(0) int currentSetIndex,
    required List<SessionSetState> sets,
  }) = _ExerciseSessionState;

  factory ExerciseSessionState.fromJson(Map<String, dynamic> json) =>
      _$ExerciseSessionStateFromJson(json);
}

@freezed
class WorkoutSessionState with _$WorkoutSessionState {
  const factory WorkoutSessionState({
    required String instanceId,
    required String templateId,
    required String workoutId,
    @Default('') String scheduleToken,
    required String workoutName,
    required String dayLabel,
    required int estimatedDurationMinutes,
    required List<ExerciseSessionState> exercises,
    DateTime? startedAt,
    Map<String, dynamic>? prescription,
    DateTime? restEndsAt,
    int? pausedRestSeconds,
    @Default(true) bool autoRest,
    Map<String, dynamic>? lastResolution,
    @Default(0) int currentExerciseIndex,
  }) = _WorkoutSessionState;

  factory WorkoutSessionState.fromJson(Map<String, dynamic> json) =>
      _$WorkoutSessionStateFromJson(json);
}

extension RecordingSession on WorkoutSessionState {
  /// Preserve the IDs, edits and cursor of a pre-upgrade draft.
  WorkoutSessionState workingSetsOnly() {
    if (!exercises.any((e) => e.sets.any((s) => s.role == SetKinds.warmup))) {
      return this;
    }
    final filtered = <ExerciseSessionState>[];
    var exerciseIndex = 0;
    for (var i = 0; i < exercises.length; i++) {
      final exercise = exercises[i];
      final sets = exercise.sets
          .where((s) => s.role != SetKinds.warmup)
          .toList();
      if (i == currentExerciseIndex) exerciseIndex = filtered.length;
      if (sets.isEmpty) continue;
      final index = exercise.sets
          .take(exercise.currentSetIndex.clamp(0, exercise.sets.length))
          .where((s) => s.role != SetKinds.warmup)
          .length;
      filtered.add(
        exercise.copyWith(
          sets: sets,
          currentSetIndex: index.clamp(0, sets.length - 1),
        ),
      );
    }
    return copyWith(
      exercises: filtered,
      currentExerciseIndex: filtered.isEmpty
          ? 0
          : exerciseIndex.clamp(0, filtered.length - 1),
    );
  }
}

extension ActualExerciseGroups on ExerciseSessionState {
  ExerciseSessionState identityAt(int index) {
    final s = sets[index];
    return s.performedExerciseId == null
        ? this
        : copyWith(
            exerciseId: s.performedExerciseId!,
            exerciseName: s.performedExerciseName ?? exerciseName,
            displayLoadUnit: s.performedUnit ?? displayLoadUnit,
          );
  }

  Iterable<ExerciseSessionState> get recordedGroups sync* {
    var start = 0;
    while (start < sets.length) {
      final group = identityAt(start);
      var end = start + 1;
      while (end < sets.length &&
          identityAt(end).exerciseId == group.exerciseId &&
          identityAt(end).displayLoadUnit == group.displayLoadUnit) {
        end++;
      }
      yield group.copyWith(sets: sets.sublist(start, end), currentSetIndex: 0);
      start = end;
    }
  }
}

@freezed
class TodayWorkoutSummary with _$TodayWorkoutSummary {
  const factory TodayWorkoutSummary({
    required String instanceId,
    required String workoutId,
    required String workoutName,
    required String dayLabel,
    required int currentWeekNumber,
    required int currentDayNumber,
    required int cycleWeekCount,
    required int workoutsPerWeek,
    required String primaryExerciseId,
    required String primaryExerciseName,
    required int estimatedDurationMinutes,
    required int exerciseCount,
  }) = _TodayWorkoutSummary;

  factory TodayWorkoutSummary.fromJson(Map<String, dynamic> json) =>
      _$TodayWorkoutSummaryFromJson(json);
}

extension CompletedScheduleProgress on TodayWorkoutSummary {
  double get completedCycleFraction {
    final planned = cycleWeekCount * workoutsPerWeek;
    if (planned <= 0) return 0;
    return (((currentWeekNumber - 1) * workoutsPerWeek + currentDayNumber - 1) /
            planned)
        .clamp(0.0, 1.0);
  }
}
