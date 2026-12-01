import 'package:fittin_v2/src/domain/models/training_max.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'workout_log.freezed.dart';
part 'workout_log.g.dart';

@freezed
class WorkoutLog with _$WorkoutLog {
  const factory WorkoutLog({
    @Default('') String logId,
    required String instanceId,
    required String workoutId,
    required String workoutName,
    required String dayLabel,
    required DateTime completedAt,
    DateTime? startedAt,
    Map<String, dynamic>? prescription,
    required List<ExerciseLog> exercises,
    WorkoutProgressionSnapshot? preConclusionSnapshot,
    WorkoutProgressionSnapshot? postConclusionSnapshot,
  }) = _WorkoutLog;

  factory WorkoutLog.fromJson(Map<String, dynamic> json) =>
      _$WorkoutLogFromJson(json);
}

@freezed
class WorkoutProgressionSnapshot with _$WorkoutProgressionSnapshot {
  const factory WorkoutProgressionSnapshot({
    required String templateId,
    required int currentWorkoutIndex,
    required TrainingMaxProfile trainingMaxProfile,
    required Map<String, dynamic> engineState,
    required List<TrainingState> states,
  }) = _WorkoutProgressionSnapshot;

  factory WorkoutProgressionSnapshot.fromJson(Map<String, dynamic> json) =>
      _$WorkoutProgressionSnapshotFromJson(json);
}

@freezed
class ExerciseLog with _$ExerciseLog {
  const factory ExerciseLog({
    required String exerciseId,
    @Default('') String exerciseDefinitionId,
    required String exerciseName,
    required String stageId,
    @Default(LoadUnits.kg) String displayLoadUnit,
    required List<SetLog> sets,
  }) = _ExerciseLog;

  factory ExerciseLog.fromJson(Map<String, dynamic> json) =>
      _$ExerciseLogFromJson(json);
}

@freezed
class SetLog with _$SetLog {
  const factory SetLog({
    String? id,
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
    @Default(false) bool isAmrap,
    @Default(false) bool isCompleted,
    @Default(false) bool isSkipped,
  }) = _SetLog;

  factory SetLog.fromJson(Map<String, dynamic> json) => _$SetLogFromJson(json);
}

/// Old histories may contain warm-ups or use the legacy "work" role.
/// Keep stored rows intact; only performed work contributes to analytics.
extension PerformedSet on SetLog {
  bool get comparableRecord =>
      countsAsWork &&
      completedReps > 0 &&
      !{'failed', 'partial', 'assisted'}.contains(outcome) &&
      technicalStandard != 'not-met';
  bool get countsAsWork =>
      role != SetKinds.warmup &&
      isCompleted &&
      !isSkipped &&
      (completedReps > 0 || dropActuals.isNotEmpty);
  double get volumeKg => countsAsWork
      ? (weight.isFinite && weight > 0 ? weight * completedReps : 0.0) +
            dropActuals.fold<double>(0, (total, s) => total + s.kg * s.reps)
      : 0.0;
}

extension WorkoutTotals on WorkoutLog {
  Iterable<SetLog> get performedSets =>
      exercises.expand((e) => e.sets).where((s) => s.countsAsWork);
  double get volumeKg => performedSets.fold(0.0, (n, s) => n + s.volumeKg);
}
