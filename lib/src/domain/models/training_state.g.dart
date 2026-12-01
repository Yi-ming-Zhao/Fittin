// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'training_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TrainingStateImpl _$$TrainingStateImplFromJson(Map<String, dynamic> json) =>
    _$TrainingStateImpl(
      workoutId: json['workoutId'] as String,
      exerciseId: json['exerciseId'] as String,
      exerciseName: json['exerciseName'] as String,
      baseWeight: (json['baseWeight'] as num).toDouble(),
      currentStageId: json['currentStageId'] as String,
      history: (json['history'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );

Map<String, dynamic> _$$TrainingStateImplToJson(_$TrainingStateImpl instance) =>
    <String, dynamic>{
      'workoutId': instance.workoutId,
      'exerciseId': instance.exerciseId,
      'exerciseName': instance.exerciseName,
      'baseWeight': instance.baseWeight,
      'currentStageId': instance.currentStageId,
      'history': instance.history,
    };

_$SessionSetStateImpl _$$SessionSetStateImplFromJson(
        Map<String, dynamic> json) =>
    _$SessionSetStateImpl(
      id: json['id'] as String,
      role: json['role'] as String,
      targetReps: (json['targetReps'] as num).toInt(),
      completedReps: (json['completedReps'] as num).toInt(),
      targetWeight: (json['targetWeight'] as num).toDouble(),
      weight: (json['weight'] as num).toDouble(),
      targetRpe: (json['targetRpe'] as num?)?.toDouble(),
      completedRpe: (json['completedRpe'] as num?)?.toDouble(),
      dropTargets: json['dropTargets'] == null
          ? const []
          : decodeDropSegments(json['dropTargets'] as List?),
      dropActuals: json['dropActuals'] == null
          ? const []
          : decodeDropSegments(json['dropActuals'] as List?),
      effortSource: json['effortSource'] as String?,
      outcome: json['outcome'] as String?,
      repsInReserve: (json['repsInReserve'] as num?)?.toInt(),
      technicalStandard: json['technicalStandard'] as String?,
      note: json['note'] as String?,
      recordedAt: json['recordedAt'] == null
          ? null
          : DateTime.parse(json['recordedAt'] as String),
      equipmentContext: json['equipmentContext'] as String? ?? '',
      performedExerciseId: json['performedExerciseId'] as String?,
      performedExerciseName: json['performedExerciseName'] as String?,
      performedUnit: json['performedUnit'] as String?,
      isAmrap: json['isAmrap'] as bool? ?? false,
      isCompleted: json['isCompleted'] as bool? ?? false,
      isSkipped: json['isSkipped'] as bool? ?? false,
    );

Map<String, dynamic> _$$SessionSetStateImplToJson(
        _$SessionSetStateImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'role': instance.role,
      'targetReps': instance.targetReps,
      'completedReps': instance.completedReps,
      'targetWeight': instance.targetWeight,
      'weight': instance.weight,
      'targetRpe': instance.targetRpe,
      'completedRpe': instance.completedRpe,
      'dropTargets': encodeDropSegments(instance.dropTargets),
      'dropActuals': encodeDropSegments(instance.dropActuals),
      'effortSource': instance.effortSource,
      'outcome': instance.outcome,
      'repsInReserve': instance.repsInReserve,
      'technicalStandard': instance.technicalStandard,
      'note': instance.note,
      'recordedAt': instance.recordedAt?.toIso8601String(),
      'equipmentContext': instance.equipmentContext,
      'performedExerciseId': instance.performedExerciseId,
      'performedExerciseName': instance.performedExerciseName,
      'performedUnit': instance.performedUnit,
      'isAmrap': instance.isAmrap,
      'isCompleted': instance.isCompleted,
      'isSkipped': instance.isSkipped,
    };

_$ExerciseSessionStateImpl _$$ExerciseSessionStateImplFromJson(
        Map<String, dynamic> json) =>
    _$ExerciseSessionStateImpl(
      id: json['id'] as String,
      exerciseId: json['exerciseId'] as String,
      exerciseName: json['exerciseName'] as String,
      tier: json['tier'] as String,
      restSeconds: (json['restSeconds'] as num).toInt(),
      stageId: json['stageId'] as String,
      displayLoadUnit: json['displayLoadUnit'] as String? ?? LoadUnits.kg,
      showsPlateBreakdown: json['showsPlateBreakdown'] as bool? ?? false,
      isSubstituted: json['isSubstituted'] as bool? ?? false,
      originalExerciseId: json['originalExerciseId'] as String?,
      currentSetIndex: (json['currentSetIndex'] as num?)?.toInt() ?? 0,
      sets: (json['sets'] as List<dynamic>)
          .map((e) => SessionSetState.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$$ExerciseSessionStateImplToJson(
        _$ExerciseSessionStateImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'exerciseId': instance.exerciseId,
      'exerciseName': instance.exerciseName,
      'tier': instance.tier,
      'restSeconds': instance.restSeconds,
      'stageId': instance.stageId,
      'displayLoadUnit': instance.displayLoadUnit,
      'showsPlateBreakdown': instance.showsPlateBreakdown,
      'isSubstituted': instance.isSubstituted,
      'originalExerciseId': instance.originalExerciseId,
      'currentSetIndex': instance.currentSetIndex,
      'sets': instance.sets,
    };

_$WorkoutSessionStateImpl _$$WorkoutSessionStateImplFromJson(
        Map<String, dynamic> json) =>
    _$WorkoutSessionStateImpl(
      instanceId: json['instanceId'] as String,
      templateId: json['templateId'] as String,
      workoutId: json['workoutId'] as String,
      scheduleToken: json['scheduleToken'] as String? ?? '',
      workoutName: json['workoutName'] as String,
      dayLabel: json['dayLabel'] as String,
      estimatedDurationMinutes:
          (json['estimatedDurationMinutes'] as num).toInt(),
      exercises: (json['exercises'] as List<dynamic>)
          .map((e) => ExerciseSessionState.fromJson(e as Map<String, dynamic>))
          .toList(),
      startedAt: json['startedAt'] == null
          ? null
          : DateTime.parse(json['startedAt'] as String),
      prescription: json['prescription'] as Map<String, dynamic>?,
      restEndsAt: json['restEndsAt'] == null
          ? null
          : DateTime.parse(json['restEndsAt'] as String),
      pausedRestSeconds: (json['pausedRestSeconds'] as num?)?.toInt(),
      autoRest: json['autoRest'] as bool? ?? true,
      lastResolution: json['lastResolution'] as Map<String, dynamic>?,
      currentExerciseIndex:
          (json['currentExerciseIndex'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$$WorkoutSessionStateImplToJson(
        _$WorkoutSessionStateImpl instance) =>
    <String, dynamic>{
      'instanceId': instance.instanceId,
      'templateId': instance.templateId,
      'workoutId': instance.workoutId,
      'scheduleToken': instance.scheduleToken,
      'workoutName': instance.workoutName,
      'dayLabel': instance.dayLabel,
      'estimatedDurationMinutes': instance.estimatedDurationMinutes,
      'exercises': instance.exercises,
      'startedAt': instance.startedAt?.toIso8601String(),
      'prescription': instance.prescription,
      'restEndsAt': instance.restEndsAt?.toIso8601String(),
      'pausedRestSeconds': instance.pausedRestSeconds,
      'autoRest': instance.autoRest,
      'lastResolution': instance.lastResolution,
      'currentExerciseIndex': instance.currentExerciseIndex,
    };

_$TodayWorkoutSummaryImpl _$$TodayWorkoutSummaryImplFromJson(
        Map<String, dynamic> json) =>
    _$TodayWorkoutSummaryImpl(
      instanceId: json['instanceId'] as String,
      workoutId: json['workoutId'] as String,
      workoutName: json['workoutName'] as String,
      dayLabel: json['dayLabel'] as String,
      currentWeekNumber: (json['currentWeekNumber'] as num).toInt(),
      currentDayNumber: (json['currentDayNumber'] as num).toInt(),
      cycleWeekCount: (json['cycleWeekCount'] as num).toInt(),
      workoutsPerWeek: (json['workoutsPerWeek'] as num).toInt(),
      primaryExerciseId: json['primaryExerciseId'] as String,
      primaryExerciseName: json['primaryExerciseName'] as String,
      estimatedDurationMinutes:
          (json['estimatedDurationMinutes'] as num).toInt(),
      exerciseCount: (json['exerciseCount'] as num).toInt(),
    );

Map<String, dynamic> _$$TodayWorkoutSummaryImplToJson(
        _$TodayWorkoutSummaryImpl instance) =>
    <String, dynamic>{
      'instanceId': instance.instanceId,
      'workoutId': instance.workoutId,
      'workoutName': instance.workoutName,
      'dayLabel': instance.dayLabel,
      'currentWeekNumber': instance.currentWeekNumber,
      'currentDayNumber': instance.currentDayNumber,
      'cycleWeekCount': instance.cycleWeekCount,
      'workoutsPerWeek': instance.workoutsPerWeek,
      'primaryExerciseId': instance.primaryExerciseId,
      'primaryExerciseName': instance.primaryExerciseName,
      'estimatedDurationMinutes': instance.estimatedDurationMinutes,
      'exerciseCount': instance.exerciseCount,
    };
