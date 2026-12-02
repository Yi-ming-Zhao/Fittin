import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:fittin_v2/src/application/exercise_library_provider.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/sync/sync_models.dart';
import 'package:fittin_v2/src/domain/exercise_library.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/microcycle_schedule.dart';
import 'package:fittin_v2/src/domain/program_engine.dart';
import 'package:uuid/uuid.dart';

abstract class TodayWorkoutGateway {
  Future<PlanTemplate> loadActiveTemplate();

  Future<TodayWorkoutSummary> loadTodayWorkoutSummary();

  Future<WorkoutSessionState> loadTodayWorkoutSession();

  Future<List<Workout>> loadRemainingMicrocycleWorkouts();

  Future<void> reorderTodayWorkout(String workoutId, {String? expectedToken});

  Future<void> skipTodayWorkout({String? expectedToken}) =>
      throw UnimplementedError();

  Future<void> concludeWorkoutSession(WorkoutSessionState session);

  Future<PlanTemplate> importSharedTemplate(PlanTemplate template);
}

class DatabaseTodayWorkoutGateway implements TodayWorkoutGateway {
  DatabaseTodayWorkoutGateway(
    this._repository, {
    this.ownerUserId,
    Future<ExerciseLibrary> Function()? exerciseLibraryLoader,
  }) : _exerciseLibraryLoader =
           exerciseLibraryLoader ?? ExerciseLibraryLoader().load;

  final DatabaseRepository _repository;
  final String? ownerUserId;
  final Future<ExerciseLibrary> Function() _exerciseLibraryLoader;
  Future<ExerciseLibrary>? _exerciseLibraryFuture;

  @override
  Future<PlanTemplate> loadActiveTemplate() async {
    final context = await _loadContext();
    return context.template;
  }

  @override
  Future<TodayWorkoutSummary> loadTodayWorkoutSummary() async {
    final context = await _loadContext();
    final workout = context.workout;
    final configuredWeeks = context.template.engineConfig['cycleLengthWeeks'];
    final hasRetestWeek =
        context.template.engineConfig['retestWeekStage'] is String;
    final cycleWeekCount =
        (context.instance.engineState['cycleLengthWeeks'] as num?)?.toInt() ??
        (configuredWeeks is int && configuredWeeks > 0
            ? configuredWeeks + (hasRetestWeek ? 1 : 0)
            : null) ??
        workout.exercises.first.stages.length;
    final currentWeekIndex =
        (context.instance.engineState['currentWeekIndex'] as num?)?.toInt() ??
        (hasRetestWeek ? context.schedule.cycleGeneration : 0);
    final workoutsPerWeek = context.template.workoutsPerCycleWeek();
    final retest = LinearProgramEngine.scheduledRetestStage(
      context.template,
      context.instance,
      workout,
    );
    final exercises = retest == null
        ? workout.exercises
        : workout.exercises
              .where((e) => e.stages.any((s) => s.id == retest))
              .toList();
    return TodayWorkoutSummary(
      instanceId: context.instance.instanceId,
      workoutId: workout.id,
      workoutName: workout.name,
      dayLabel: workout.dayLabel,
      currentWeekNumber: (currentWeekIndex % cycleWeekCount) + 1,
      currentDayNumber:
          (context.instance.currentWorkoutIndex % workoutsPerWeek) + 1,
      cycleWeekCount: cycleWeekCount,
      workoutsPerWeek: workoutsPerWeek,
      primaryExerciseId: exercises.first.id,
      primaryExerciseName: exercises.first.name,
      estimatedDurationMinutes: workout.estimatedDurationMinutes,
      exerciseCount: exercises.length,
    );
  }

  @override
  Future<WorkoutSessionState> loadTodayWorkoutSession() async {
    final context = await _loadContext();
    final session =
        ProgramEngineDispatcher.resolve(
          context.template.engineFamily,
        ).buildSession(
          template: context.template,
          instance: context.instance,
          workout: context.workout,
          stateByExerciseId: context.stateByExerciseId,
        );
    return _withCanonicalExerciseIds(
      session: session.copyWith(
        startedAt: DateTime.now().toUtc(),
        prescription: {
          'version': 1,
          'templateId': context.template.id,
          'templateName': context.template.name,
          'digest': sha256
              .convert(utf8.encode(jsonEncode(context.template.toJson())))
              .toString(),
          'workout': jsonDecode(jsonEncode(context.workout.toJson())),
          'trainingMax': context.instance.trainingMaxProfile.toJson(),
          'bases': {
            for (final e in context.stateByExerciseId.entries)
              e.key: e.value.baseWeight,
          },
          'utcOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
        },
      ),
      template: context.template,
      library: await _exerciseLibrary(),
    );
  }

  @override
  Future<List<Workout>> loadRemainingMicrocycleWorkouts() async {
    final context = await _loadContext();
    final released = releasedWorkoutQueue(context.instance);
    if (released.isNotEmpty) {
      return released.toSet().map(context.template.findWorkoutById).toList();
    }
    return context.schedule.remainingWorkoutIds
        .map(context.template.findWorkoutById)
        .toList(growable: false);
  }

  @override
  Future<void> reorderTodayWorkout(
    String workoutId, {
    String? expectedToken,
  }) async {
    final context = await _loadContext();
    if (expectedToken != null &&
        expectedToken != buildWorkoutScheduleToken(context.instance)) {
      throw StateError('Training schedule changed. Reload and try again.');
    }
    final released = releasedWorkoutQueue(context.instance);
    if (released.isNotEmpty) {
      if (!released.contains(workoutId)) {
        throw StateError('Training day is no longer pending.');
      }
    }
    if (context.workout.id == workoutId) return;
    final draft = await _repository.fetchActiveSessionDraft(
      context.instance.instanceId,
      ownerUserId: ownerUserId,
    );
    if (draft != null) {
      throw StateError(
        'Finish or discard the active workout before changing today\'s training day.',
      );
    }
    final reorderedReleased = [...released];
    if (reorderedReleased.remove(workoutId)) {
      reorderedReleased.insert(0, workoutId);
    }
    final updatedEngineState = released.isNotEmpty
        ? {
            ...context.instance.engineState,
            releasedWorkoutQueueEngineKey: reorderedReleased,
          }
        : reorderMicrocycleEngineState(
            template: context.template,
            instance: context.instance,
            nextWorkoutId: workoutId,
          );
    await _repository.trainingTransaction(() async {
      if (await _repository.fetchActiveSessionDraft(
            context.instance.instanceId,
            ownerUserId: ownerUserId,
          ) !=
          null) {
        throw StateError(
          'Finish or discard the active workout before changing the schedule.',
        );
      }
      await _repository.updateInstanceEngineState(
        instanceId: context.instance.instanceId,
        ownerUserId: ownerUserId,
        expectedVersion: context.instance.version,
        engineState: updatedEngineState,
      );
    });
  }

  @override
  Future<void> skipTodayWorkout({String? expectedToken}) async {
    final context = await _loadContext();
    if (expectedToken != null &&
        expectedToken != buildWorkoutScheduleToken(context.instance)) {
      throw StateError('Training schedule changed. Reload and try again.');
    }
    final next = skipScheduledWorkout(
      template: context.template,
      instance: context.instance,
    );
    await _repository.trainingTransaction(() async {
      if (await _repository.fetchActiveSessionDraft(
            context.instance.instanceId,
            ownerUserId: ownerUserId,
          ) !=
          null) {
        throw StateError(
          'Finish or discard the active workout before skipping a day.',
        );
      }
      await _repository.updateInstanceEngineState(
        instanceId: context.instance.instanceId,
        ownerUserId: ownerUserId,
        expectedVersion: context.instance.version,
        engineState: next.engineState,
        currentWorkoutIndex: next.currentWorkoutIndex,
        states: next.states,
      );
    });
  }

  @override
  Future<void> concludeWorkoutSession(WorkoutSessionState session) async {
    final logId = workoutConclusionLogId(session);
    final existingLog = await _repository.fetchWorkoutLogById(
      logId,
      ownerUserId: ownerUserId,
    );
    if (existingLog != null) {
      if (existingLog.instanceId != session.instanceId ||
          existingLog.workoutId != session.workoutId) {
        throw StateError('The workout conclusion ID is already in use.');
      }
      final current = await _repository.fetchInstance(session.instanceId);
      final existingPost = existingLog.postConclusionSnapshot;
      if (current != null &&
          current.ownerUserId == ownerUserId &&
          existingPost != null &&
          instanceMatchesWorkoutProgressionSnapshot(current, existingPost)) {
        return;
      }
    }

    final context = await _loadContext();
    final engine = ProgramEngineDispatcher.resolve(
      context.template.engineFamily,
    );
    final library = await _exerciseLibrary();
    final scheduledSession = _withCanonicalExerciseIds(
      session: engine.buildSession(
        template: context.template,
        instance: context.instance,
        workout: context.workout,
        stateByExerciseId: context.stateByExerciseId,
      ),
      template: context.template,
      library: library,
    );
    final canonicalSession = _withCanonicalExerciseIds(
      session: session,
      template: context.template,
      library: library,
    );
    if (!workoutSessionMatchesSchedule(canonicalSession, scheduledSession)) {
      throw StateError(
        'This workout is no longer the active scheduled session. '
        'Return Home and open the current workout.',
      );
    }

    final result = engine.conclude(
      template: context.template,
      instance: context.instance,
      session: canonicalSession,
      stateByExerciseId: context.stateByExerciseId,
    );

    final releasedQueue = releasedWorkoutQueue(context.instance);
    final postInstance = context.instance.copyWith(
      currentWorkoutIndex: releasedQueue.isNotEmpty
          ? context.instance.currentWorkoutIndex
          : result.nextWorkoutIndex,
      engineState: releasedQueue.isNotEmpty
          ? {
              ...context.instance.engineState,
              releasedWorkoutQueueEngineKey: releasedQueue.skip(1).toList(),
            }
          : normalizeMicrocycleAfterAdvance(
              template: context.template,
              nextWorkoutIndex: result.nextWorkoutIndex,
              engineState: result.updatedEngineState,
            ),
      states: releasedQueue.isNotEmpty
          ? context.instance.states
          : result.updatedStates,
    );
    final completedAt = existingLog?.completedAt ?? DateTime.now();

    await _repository.commitWorkoutConclusion(
      logRecord: WorkoutLog(
        instanceId: context.instance.instanceId,
        workoutId: canonicalSession.workoutId,
        logId: logId,
        workoutName: canonicalSession.workoutName,
        dayLabel: canonicalSession.dayLabel,
        completedAt: completedAt,
        startedAt: canonicalSession.startedAt,
        prescription: canonicalSession.prescription,
        exercises: result.logs,
        preConclusionSnapshot: _snapshotFromInstance(context.instance),
        postConclusionSnapshot: _snapshotFromInstance(postInstance),
      ),
      expectedInstance: context.instance,
      postInstance: postInstance,
      ownerUserId: ownerUserId,
      syncStatus: ownerUserId == null
          ? SyncStatusKeys.localOnly
          : SyncStatusKeys.pendingUpload,
    );
  }

  @override
  Future<PlanTemplate> importSharedTemplate(PlanTemplate template) {
    return _repository.importSharedTemplate(template, ownerUserId: ownerUserId);
  }

  Future<_ProgramContext> _loadContext() async {
    await _repository.ensureDefaultProgramSeeded();
    final instance = await _repository.fetchActiveInstanceForUser(ownerUserId);
    final template = instance == null
        ? null
        : await _repository.fetchTemplate(instance.templateId);

    if (template == null || instance == null) {
      throw StateError(
        'No active training plan instance. Open Plan Library to start one.',
      );
    }

    final schedule = resolveMicrocycleSchedule(
      template: template,
      instance: instance,
    );
    final released = releasedWorkoutQueue(instance);
    final workout = template.findWorkoutById(
      released.isNotEmpty ? released.first : schedule.currentWorkoutId,
    );
    final stateByExerciseId = {
      for (final state in instance.states) state.exerciseId: state,
    };

    return _ProgramContext(
      template: template,
      instance: instance,
      workout: workout,
      stateByExerciseId: stateByExerciseId,
      schedule: schedule,
    );
  }

  Future<ExerciseLibrary> _exerciseLibrary() {
    return _exerciseLibraryFuture ??= _exerciseLibraryLoader();
  }
}

String workoutConclusionLogId(WorkoutSessionState session) {
  return const Uuid().v5(
    Namespace.url.value,
    'fittin:workout-conclusion:${session.instanceId}:${session.scheduleToken}',
  );
}

WorkoutSessionState _withCanonicalExerciseIds({
  required WorkoutSessionState session,
  required PlanTemplate template,
  required ExerciseLibrary library,
}) {
  final recordable = session.workingSetsOnly();
  return recordable.copyWith(
    exercises: [
      for (final sessionExercise in recordable.exercises)
        _withCanonicalExerciseId(
          sessionExercise: sessionExercise,
          templateExercise: template.findExerciseById(sessionExercise.id),
          library: library,
        ),
    ],
  );
}

ExerciseSessionState _withCanonicalExerciseId({
  required ExerciseSessionState sessionExercise,
  required Exercise templateExercise,
  required ExerciseLibrary library,
}) {
  if (sessionExercise.exerciseId.startsWith('user-exercise:')) {
    return sessionExercise;
  }
  final resolved = library.resolve(
    exerciseId: sessionExercise.exerciseId,
    name: sessionExercise.exerciseName.isEmpty
        ? templateExercise.name
        : sessionExercise.exerciseName,
  );
  return sessionExercise.copyWith(exerciseId: resolved.id);
}

/// The old bundled GZCLP erroneously marked the last 3x10 T2 set AMRAP.
/// Normalize that single flag only on a pre-upgrade draft; all subsequent
/// identity, token, weight and reps checks still apply.
WorkoutSessionState migrateRecordingDraft(
  WorkoutSessionState raw,
  WorkoutSessionState scheduled,
) {
  final draft = raw.workingSetsOnly();
  if (identical(draft, raw) || draft.templateId != 'gzclp-4day-12week') {
    return draft;
  }
  final byId = {for (final e in scheduled.exercises) e.id: e};
  return draft.copyWith(
    exercises: [
      for (final e in draft.exercises)
        if (e.stageId == 't2-3x10' &&
            e.sets.length == 3 &&
            e.sets.last.isAmrap &&
            byId[e.id]?.sets.lastOrNull?.isAmrap == false)
          e.copyWith(
            sets: [...e.sets.take(2), e.sets.last.copyWith(isAmrap: false)],
          )
        else
          e,
    ],
  );
}

bool workoutSessionMatchesSchedule(
  WorkoutSessionState candidate,
  WorkoutSessionState scheduled,
) {
  if (candidate.instanceId != scheduled.instanceId ||
      candidate.templateId != scheduled.templateId ||
      candidate.workoutId != scheduled.workoutId) {
    return false;
  }

  if (candidate.scheduleToken.isNotEmpty &&
      scheduled.scheduleToken.isNotEmpty &&
      candidate.scheduleToken != scheduled.scheduleToken) {
    return false;
  }

  if (candidate.exercises.length != scheduled.exercises.length) {
    return false;
  }
  for (
    var exerciseIndex = 0;
    exerciseIndex < candidate.exercises.length;
    exerciseIndex++
  ) {
    final candidateExercise = candidate.exercises[exerciseIndex];
    final scheduledExercise = scheduled.exercises[exerciseIndex];
    if (candidateExercise.id != scheduledExercise.id ||
        candidateExercise.stageId != scheduledExercise.stageId ||
        candidateExercise.sets.length < scheduledExercise.sets.length ||
        candidateExercise.sets
            .skip(scheduledExercise.sets.length)
            .any((s) => s.role != 'extra' || !s.id.startsWith('extra:')) ||
        candidateExercise.sets.map((s) => s.id).toSet().length !=
            candidateExercise.sets.length) {
      return false;
    }
    for (
      var setIndex = 0;
      setIndex < scheduledExercise.sets.length;
      setIndex++
    ) {
      final candidateSet = candidateExercise.sets[setIndex];
      final scheduledSet = scheduledExercise.sets[setIndex];
      if (candidateSet.id != scheduledSet.id ||
          candidateSet.role != scheduledSet.role ||
          candidateSet.targetReps != scheduledSet.targetReps ||
          candidateSet.targetWeight != scheduledSet.targetWeight ||
          candidateSet.targetRpe != scheduledSet.targetRpe ||
          candidateSet.isAmrap != scheduledSet.isAmrap) {
        return false;
      }
    }
  }
  return true;
}

WorkoutProgressionSnapshot _snapshotFromInstance(
  StoredTrainingInstance instance,
) {
  return WorkoutProgressionSnapshot(
    templateId: instance.templateId,
    currentWorkoutIndex: instance.currentWorkoutIndex,
    trainingMaxProfile: instance.trainingMaxProfile,
    engineState: instance.engineState,
    states: instance.states,
  );
}

class _ProgramContext {
  _ProgramContext({
    required this.template,
    required this.instance,
    required this.workout,
    required this.stateByExerciseId,
    required this.schedule,
  });

  final PlanTemplate template;
  final StoredTrainingInstance instance;
  final Workout workout;
  final Map<String, TrainingState> stateByExerciseId;
  final MicrocycleSchedule schedule;
}
