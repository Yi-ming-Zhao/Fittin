import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';

/// Keeps trusted identity and progression metadata on the original log.
WorkoutSessionState sessionForHistory(WorkoutLog log) => WorkoutSessionState(
  instanceId: log.instanceId,
  templateId: log.preConclusionSnapshot?.templateId ?? '',
  workoutId: log.workoutId,
  workoutName: log.workoutName,
  dayLabel: log.dayLabel,
  estimatedDurationMinutes: 0,
  exercises: [
    for (var index = 0; index < log.exercises.length; index++)
      ExerciseSessionState(
        id: log.exercises[index].exerciseId,
        exerciseId: log.exercises[index].exerciseDefinitionId,
        exerciseName: log.exercises[index].exerciseName,
        tier: 'T3',
        restSeconds: 60,
        stageId: log.exercises[index].stageId,
        displayLoadUnit: log.exercises[index].displayLoadUnit,
        sets: [
          for (
            var setIndex = 0;
            setIndex < log.exercises[index].sets.length;
            setIndex++
          )
            SessionSetState.fromJson({
              ...log.exercises[index].sets[setIndex].toJson(),
              'id': 'history-$index-$setIndex',
            }),
        ],
      ),
  ],
).workingSetsOnly();

WorkoutLog applySessionToHistory(
  WorkoutLog original,
  WorkoutSessionState session, {
  DateTime? completedAt,
}) => original.copyWith(
  completedAt: completedAt ?? original.completedAt,
  exercises: [
    if (original.exercises.isNotEmpty)
      for (var i = 0; i < original.exercises.length; i++)
        _mergeRecordedWork(original.exercises[i], i, session)
    else
      for (final exercise in session.workingSetsOnly().exercises.expand(
        (e) => e.recordedGroups,
      ))
        ExerciseLog(
          exerciseId: exercise.id,
          exerciseDefinitionId: exercise.exerciseId,
          exerciseName: exercise.exerciseName,
          stageId: exercise.stageId,
          displayLoadUnit: exercise.displayLoadUnit,
          sets: [
            for (final set in exercise.sets) SetLog.fromJson(set.toJson()),
          ],
        ),
  ],
);

ExerciseLog _mergeRecordedWork(
  ExerciseLog original,
  int index,
  WorkoutSessionState session,
) {
  final exercise = session.exercises
      .where((e) => e.sets.any((s) => s.id.startsWith('history-$index-')))
      .firstOrNull;
  if (exercise == null) return original;
  final byId = {for (final s in exercise.sets) s.id: s};
  return original.copyWith(
    exerciseDefinitionId: exercise.exerciseId,
    exerciseName: exercise.exerciseName,
    displayLoadUnit: exercise.displayLoadUnit,
    sets: [
      for (var i = 0; i < original.sets.length; i++)
        if (original.sets[i].role != 'warmup' &&
            byId.containsKey('history-$index-$i'))
          SetLog.fromJson(
            byId['history-$index-$i']!.toJson(),
          ).copyWith(id: original.sets[i].id)
        else
          original.sets[i],
    ],
  );
}
