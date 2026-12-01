// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$WorkoutLogImpl _$$WorkoutLogImplFromJson(Map<String, dynamic> json) =>
    _$WorkoutLogImpl(
      logId: json['logId'] as String? ?? '',
      instanceId: json['instanceId'] as String,
      workoutId: json['workoutId'] as String,
      workoutName: json['workoutName'] as String,
      dayLabel: json['dayLabel'] as String,
      completedAt: DateTime.parse(json['completedAt'] as String),
      startedAt: json['startedAt'] == null
          ? null
          : DateTime.parse(json['startedAt'] as String),
      prescription: json['prescription'] as Map<String, dynamic>?,
      exercises: (json['exercises'] as List<dynamic>)
          .map((e) => ExerciseLog.fromJson(e as Map<String, dynamic>))
          .toList(),
      preConclusionSnapshot: json['preConclusionSnapshot'] == null
          ? null
          : WorkoutProgressionSnapshot.fromJson(
              json['preConclusionSnapshot'] as Map<String, dynamic>),
      postConclusionSnapshot: json['postConclusionSnapshot'] == null
          ? null
          : WorkoutProgressionSnapshot.fromJson(
              json['postConclusionSnapshot'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$$WorkoutLogImplToJson(_$WorkoutLogImpl instance) =>
    <String, dynamic>{
      'logId': instance.logId,
      'instanceId': instance.instanceId,
      'workoutId': instance.workoutId,
      'workoutName': instance.workoutName,
      'dayLabel': instance.dayLabel,
      'completedAt': instance.completedAt.toIso8601String(),
      'startedAt': instance.startedAt?.toIso8601String(),
      'prescription': instance.prescription,
      'exercises': instance.exercises,
      'preConclusionSnapshot': instance.preConclusionSnapshot,
      'postConclusionSnapshot': instance.postConclusionSnapshot,
    };

_$WorkoutProgressionSnapshotImpl _$$WorkoutProgressionSnapshotImplFromJson(
        Map<String, dynamic> json) =>
    _$WorkoutProgressionSnapshotImpl(
      templateId: json['templateId'] as String,
      currentWorkoutIndex: (json['currentWorkoutIndex'] as num).toInt(),
      trainingMaxProfile: TrainingMaxProfile.fromJson(
          json['trainingMaxProfile'] as Map<String, dynamic>),
      engineState: json['engineState'] as Map<String, dynamic>,
      states: (json['states'] as List<dynamic>)
          .map((e) => TrainingState.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$$WorkoutProgressionSnapshotImplToJson(
        _$WorkoutProgressionSnapshotImpl instance) =>
    <String, dynamic>{
      'templateId': instance.templateId,
      'currentWorkoutIndex': instance.currentWorkoutIndex,
      'trainingMaxProfile': instance.trainingMaxProfile,
      'engineState': instance.engineState,
      'states': instance.states,
    };

_$ExerciseLogImpl _$$ExerciseLogImplFromJson(Map<String, dynamic> json) =>
    _$ExerciseLogImpl(
      exerciseId: json['exerciseId'] as String,
      exerciseDefinitionId: json['exerciseDefinitionId'] as String? ?? '',
      exerciseName: json['exerciseName'] as String,
      stageId: json['stageId'] as String,
      displayLoadUnit: json['displayLoadUnit'] as String? ?? LoadUnits.kg,
      sets: (json['sets'] as List<dynamic>)
          .map((e) => SetLog.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$$ExerciseLogImplToJson(_$ExerciseLogImpl instance) =>
    <String, dynamic>{
      'exerciseId': instance.exerciseId,
      'exerciseDefinitionId': instance.exerciseDefinitionId,
      'exerciseName': instance.exerciseName,
      'stageId': instance.stageId,
      'displayLoadUnit': instance.displayLoadUnit,
      'sets': instance.sets,
    };

_$SetLogImpl _$$SetLogImplFromJson(Map<String, dynamic> json) => _$SetLogImpl(
      id: json['id'] as String?,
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
      isAmrap: json['isAmrap'] as bool? ?? false,
      isCompleted: json['isCompleted'] as bool? ?? false,
      isSkipped: json['isSkipped'] as bool? ?? false,
    );

Map<String, dynamic> _$$SetLogImplToJson(_$SetLogImpl instance) =>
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
      'isAmrap': instance.isAmrap,
      'isCompleted': instance.isCompleted,
      'isSkipped': instance.isSkipped,
    };
