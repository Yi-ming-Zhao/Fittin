import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fittin_v2/src/application/auth_provider.dart';
import 'package:fittin_v2/src/application/exercise_library_provider.dart';
import 'package:fittin_v2/src/application/progress_analytics_provider.dart';
import 'package:fittin_v2/src/application/sync_provider.dart';
import 'package:fittin_v2/src/application/sync_refresh_provider.dart';
import 'package:fittin_v2/src/application/services/today_workout_gateway.dart';
import 'package:fittin_v2/src/application/services/free_session_completion.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/custom_exercise.dart';
import 'package:fittin_v2/src/domain/exercise_library.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';

final databaseRepositoryProvider = Provider<DatabaseRepository>((ref) {
  throw UnimplementedError(
    'databaseRepositoryProvider must be overridden in ProviderScope.',
  );
});

final todayWorkoutGatewayProvider = Provider<TodayWorkoutGateway>((ref) {
  final repository = ref.watch(databaseRepositoryProvider);
  final ownerUserId = ref.watch(currentUserIdProvider);
  return DatabaseTodayWorkoutGateway(
    repository,
    ownerUserId: ownerUserId,
    exerciseLibraryLoader: () => ref.read(exerciseLibraryProvider.future),
  );
});

final todayWorkoutSummaryProvider = FutureProvider<TodayWorkoutSummary>((
  ref,
) async {
  ref.watch(syncRefreshProvider);
  final gateway = ref.watch(todayWorkoutGatewayProvider);
  return gateway.loadTodayWorkoutSummary();
});

final activeTemplateProvider = FutureProvider<PlanTemplate>((ref) async {
  ref.watch(syncRefreshProvider);
  final gateway = ref.watch(todayWorkoutGatewayProvider);
  return gateway.loadActiveTemplate();
});

final remainingMicrocycleWorkoutsProvider = FutureProvider<List<Workout>>((
  ref,
) async {
  ref.watch(syncRefreshProvider);
  return ref
      .watch(todayWorkoutGatewayProvider)
      .loadRemainingMicrocycleWorkouts();
});

final microcycleScheduleControllerProvider = Provider((ref) {
  return MicrocycleScheduleController(ref);
});

class MicrocycleScheduleController {
  const MicrocycleScheduleController(this._ref);

  final Ref _ref;

  Future<void> skipToday({String? expectedToken}) async {
    await _ref
        .read(todayWorkoutGatewayProvider)
        .skipTodayWorkout(expectedToken: expectedToken);
    _ref.invalidate(todayWorkoutSummaryProvider);
    _ref.invalidate(remainingMicrocycleWorkoutsProvider);
  }

  Future<void> moveToToday(String workoutId, {String? expectedToken}) async {
    await _ref
        .read(todayWorkoutGatewayProvider)
        .reorderTodayWorkout(workoutId, expectedToken: expectedToken);
    _ref.invalidate(todayWorkoutSummaryProvider);
    _ref.invalidate(remainingMicrocycleWorkoutsProvider);
  }
}

bool isMissingActivePlanError(Object error) {
  return error.toString().contains('No active training plan instance');
}

final activeSessionProvider =
    StateNotifierProvider<ActiveSessionNotifier, SessionState>((ref) {
      ref.watch(currentUserIdProvider);
      return ActiveSessionNotifier(ref);
    });

class SessionState {
  SessionState({
    this.isLoading = false,
    this.activeWorkout,
    this.errorMessage,
    this.draftErrorMessage,
  });

  final bool isLoading;
  final WorkoutSessionState? activeWorkout;
  final String? errorMessage;
  final String? draftErrorMessage;

  SessionState copyWith({
    bool? isLoading,
    WorkoutSessionState? activeWorkout,
    String? errorMessage,
    String? draftErrorMessage,
    bool clearError = false,
    bool clearDraftError = false,
  }) {
    return SessionState(
      isLoading: isLoading ?? this.isLoading,
      activeWorkout: activeWorkout ?? this.activeWorkout,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      draftErrorMessage: clearDraftError
          ? null
          : draftErrorMessage ?? this.draftErrorMessage,
    );
  }
}

class ActiveSessionNotifier extends StateNotifier<SessionState> {
  ActiveSessionNotifier(
    this._ref, {
    WorkoutSessionState? initialWorkout,
    this.onSaveIsolatedSession,
    this.propagateWeight = true,
    this.persistIsolatedDraft = false,
  }) : super(SessionState(activeWorkout: initialWorkout)) {
    _initialOwner = _ref.read(currentUserIdProvider);
    _persistedIsolatedDraft = initialWorkout;
    if (initialWorkout == null) {
      _restoreInFlight = _restorePersistedSession(background: true);
    }
  }

  final Ref _ref;
  late final String? _initialOwner;
  final Future<void> Function(WorkoutSessionState)? onSaveIsolatedSession;
  final bool propagateWeight;
  final bool persistIsolatedDraft;
  Future<void>? _restoreInFlight;
  Future<void>? _startInFlight;
  Future<bool>? _conclusionInFlight;
  Future<void> _draftWriteTail = Future<void>.value();
  bool _draftWritesOpen = true;
  bool _restoreFailed = false;
  Object? _lastDraftWriteError;
  WorkoutSessionState? _lastDraftSnapshot;
  WorkoutSessionState? _persistedIsolatedDraft;

  Future<void> startOrResumeSession() {
    final existing = _startInFlight;
    if (existing != null) {
      return existing;
    }
    late final Future<void> operation;
    operation = _startOrResumeSession().whenComplete(() {
      if (identical(_startInFlight, operation)) {
        _startInFlight = null;
      }
    });
    _startInFlight = operation;
    return operation;
  }

  Future<void> _startOrResumeSession() async {
    await _restoreInFlight;
    if (!_ownsSession) return;
    var previousWorkout = state.activeWorkout;

    try {
      if (_restoreFailed && previousWorkout == null) {
        await _restorePersistedSession(background: false);
        if (!_ownsSession) return;
        previousWorkout = state.activeWorkout;
      }
      state = state.copyWith(isLoading: true, clearError: true);
      final scheduledSession = await _ref
          .read(todayWorkoutGatewayProvider)
          .loadTodayWorkoutSession();
      if (!_ownsSession) return;
      if (previousWorkout != null &&
          workoutSessionMatchesSchedule(previousWorkout, scheduledSession)) {
        final resumedWorkout = previousWorkout.scheduleToken.isEmpty
            ? previousWorkout.copyWith(
                scheduleToken: scheduledSession.scheduleToken,
              )
            : previousWorkout;
        state = SessionState(activeWorkout: resumedWorkout);
        if (!identical(resumedWorkout, previousWorkout)) {
          _queueDraftSave(resumedWorkout);
        }
        return;
      }

      if (previousWorkout != null &&
          previousWorkout.instanceId == scheduledSession.instanceId) {
        await _discardDraft(previousWorkout.instanceId);
        if (!_ownsSession) return;
      }
      _draftWritesOpen = true;
      _setActiveWorkout(scheduledSession, preserveLoading: false);
    } catch (error) {
      if (!_ownsSession) return;
      state = SessionState(
        activeWorkout: previousWorkout,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> _restorePersistedSession({required bool background}) async {
    if (state.activeWorkout != null) {
      _restoreFailed = false;
      return;
    }
    if (!background) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    try {
      final session = await _loadPersistedSession();
      _restoreFailed = false;
      if (!_ownsSession) return;
      if (session == null) {
        if (!background) {
          state = state.copyWith(isLoading: false);
        }
        return;
      }
      state = SessionState(activeWorkout: session);
    } catch (error) {
      _restoreFailed = true;
      if (!mounted || background) {
        return;
      }
      state = SessionState(errorMessage: error.toString());
      rethrow;
    }
  }

  Future<WorkoutSessionState?> _loadPersistedSession() async {
    final repository = _ref.read(databaseRepositoryProvider);
    final ownerUserId = _ref.read(currentUserIdProvider);
    final activeInstance = await repository.fetchActiveInstanceForUser(
      ownerUserId,
    );
    if (activeInstance == null) {
      return null;
    }

    final rawDraft = await repository.fetchActiveSessionDraft(
      activeInstance.instanceId,
      ownerUserId: ownerUserId,
    );
    if (rawDraft == null || !_ownsSession) {
      return null;
    }
    final scheduledSession = await _ref
        .read(todayWorkoutGatewayProvider)
        .loadTodayWorkoutSession();
    if (!_ownsSession) return null;
    final persistedDraft = migrateRecordingDraft(rawDraft, scheduledSession);
    if (workoutSessionMatchesSchedule(persistedDraft, scheduledSession)) {
      if (persistedDraft.scheduleToken.isEmpty ||
          !identical(rawDraft, persistedDraft)) {
        final upgradedDraft = persistedDraft.copyWith(
          scheduleToken: scheduledSession.scheduleToken,
        );
        _queueDraftSave(upgradedDraft);
        return upgradedDraft;
      }
      return persistedDraft;
    }

    await _clearDraftIfUnchanged(repository, rawDraft);
    return null;
  }

  void selectExercise(int index) {
    final workout = state.activeWorkout;
    if (!_acceptsMutations ||
        workout == null ||
        index < 0 ||
        index >= workout.exercises.length) {
      return;
    }

    _setActiveWorkout(
      workout.copyWith(
        currentExerciseIndex: index,
        exercises: [
          for (
            var exerciseIndex = 0;
            exerciseIndex < workout.exercises.length;
            exerciseIndex++
          )
            exerciseIndex == index
                ? _withResolvedCurrentSet(workout.exercises[exerciseIndex])
                : workout.exercises[exerciseIndex],
        ],
      ),
      preserveLoading: false,
    );
  }

  void selectSet(int setIndex) {
    if (!_acceptsMutations) {
      return;
    }
    _updateCurrentExercise(
      (exercise) => exercise.copyWith(
        currentSetIndex: _clampSetIndex(setIndex, exercise.sets.length),
      ),
    );
  }

  void updateReps(int setIndex, int newReps) {
    _updateCurrentExerciseSet(
      setIndex,
      (set) => set.copyWith(
        completedReps: newReps < 0 ? 0 : (newReps > 99 ? 99 : newReps),
      ),
    );
  }

  void updateWeight(int setIndex, double newWeight) {
    final workout = state.activeWorkout;
    if (!_acceptsMutations || workout == null) {
      return;
    }

    final exerciseIndex = workout.currentExerciseIndex;
    final currentExercise = workout.exercises[exerciseIndex];
    if (setIndex < 0 || setIndex >= currentExercise.sets.length) {
      return;
    }

    final resolvedWeight = newWeight < 0 ? 0.0 : newWeight;
    final updatedSets = [
      for (var index = 0; index < currentExercise.sets.length; index++)
        if (index == setIndex ||
            (propagateWeight &&
                index > setIndex &&
                !_isResolved(currentExercise.sets[index])))
          currentExercise.sets[index].copyWith(weight: resolvedWeight)
        else
          currentExercise.sets[index],
    ];
    final updatedExercises = [...workout.exercises];
    updatedExercises[exerciseIndex] = currentExercise.copyWith(
      sets: updatedSets,
    );
    _setActiveWorkout(
      workout.copyWith(exercises: updatedExercises),
      preserveLoading: false,
    );
  }

  void updateWeightFromDisplayUnit(
    int setIndex,
    double displayWeight, {
    required String displayUnit,
  }) {
    final canonicalWeight = convertWeight(
      displayWeight,
      displayUnit,
      LoadUnits.kg,
    );
    updateWeight(setIndex, canonicalWeight);
  }

  void updateCompletedRpe(int setIndex, double? newRpe) {
    _updateCurrentExerciseSet(
      setIndex,
      (set) => set.copyWith(completedRpe: _normalizeRpe(newRpe)),
    );
  }

  void switchExerciseDisplayUnit(String unit) {
    if (!LoadUnits.supported.contains(unit)) {
      return;
    }
    _updateCurrentExercise(
      (exercise) => exercise.copyWith(displayLoadUnit: unit),
    );
  }

  bool canReplaceExercise(int index) {
    final workout = state.activeWorkout;
    if (!_acceptsMutations ||
        workout == null ||
        index < 0 ||
        index >= workout.exercises.length) {
      return false;
    }
    return workout.exercises[index].sets.every(
      (set) => !set.isCompleted && !set.isSkipped,
    );
  }

  void replaceExercise(int index, ExerciseCatalogItem replacement) {
    final workout = state.activeWorkout;
    if (!canReplaceExercise(index) || workout == null) {
      throw StateError(
        'An exercise with completed or skipped sets cannot be replaced.',
      );
    }
    final current = workout.exercises[index];
    final usesBodyweight =
        replacement.loadSemantics == ExerciseLoadSemantics.bodyweight;
    final updatedSets = [
      for (final set in current.sets)
        usesBodyweight ? set.copyWith(targetWeight: 0, weight: 0) : set,
    ];
    final displayLoadUnit = switch (replacement.loadSemantics) {
      ExerciseLoadSemantics.bodyweight => LoadUnits.bodyweight,
      ExerciseLoadSemantics.cableStack ||
      ExerciseLoadSemantics.machineStack => LoadUnits.cableStack,
      _ => LoadUnits.kg,
    };
    final updated = current.copyWith(
      exerciseId: replacement.id,
      exerciseName: replacement.nameEn,
      displayLoadUnit: displayLoadUnit,
      showsPlateBreakdown:
          replacement.equipment == ExerciseEquipment.barbell &&
          replacement.loadSemantics == ExerciseLoadSemantics.totalExternal,
      isSubstituted: true,
      originalExerciseId: current.originalExerciseId ?? current.exerciseId,
      sets: updatedSets,
    );
    final exercises = [...workout.exercises]..[index] = updated;
    _setActiveWorkout(
      workout.copyWith(exercises: exercises, currentExerciseIndex: index),
      preserveLoading: false,
    );
  }

  void completeSet(int setIndex) {
    _resolveSet(setIndex, completed: true);
  }

  void cancelSet(int setIndex) {
    _resolveSet(setIndex, completed: false);
  }

  void _resolveSet(int setIndex, {required bool completed}) {
    final workout = state.activeWorkout;
    if (!_acceptsMutations || workout == null) {
      return;
    }

    final exerciseIndex = workout.currentExerciseIndex;
    final currentExercise = workout.exercises[exerciseIndex];
    if (setIndex < 0 || setIndex >= currentExercise.sets.length) {
      return;
    }

    final updatedSets = [...currentExercise.sets];
    updatedSets[setIndex] = updatedSets[setIndex].copyWith(
      isCompleted: completed,
      isSkipped: !completed,
    );

    var nextExerciseIndex = exerciseIndex;
    var nextCurrentSetIndex = setIndex;
    final nextSetIndex = updatedSets.indexWhere((set) => !_isResolved(set));
    if (nextSetIndex == -1) {
      for (var i = exerciseIndex + 1; i < workout.exercises.length; i++) {
        final candidate = workout.exercises[i];
        if (candidate.sets.any((set) => !_isResolved(set))) {
          nextExerciseIndex = i;
          nextCurrentSetIndex = candidate.currentSetIndex;
          break;
        }
      }
    } else {
      nextCurrentSetIndex = nextSetIndex;
    }

    final updatedExercises = [...workout.exercises];
    updatedExercises[exerciseIndex] = currentExercise.copyWith(
      sets: updatedSets,
      currentSetIndex: nextSetIndex == -1
          ? currentExercise.currentSetIndex
          : nextSetIndex,
    );
    if (nextExerciseIndex != exerciseIndex) {
      updatedExercises[nextExerciseIndex] = _withResolvedCurrentSet(
        updatedExercises[nextExerciseIndex],
      ).copyWith(currentSetIndex: nextCurrentSetIndex);
    }

    _setActiveWorkout(
      workout.copyWith(
        exercises: updatedExercises,
        currentExerciseIndex: nextExerciseIndex,
      ),
      preserveLoading: false,
    );
  }

  void toggleSetComplete(int setIndex) {
    _updateCurrentExerciseSet(
      setIndex,
      (set) => set.copyWith(isCompleted: !set.isCompleted, isSkipped: false),
    );
  }

  Future<bool> concludeSession() {
    final existing = _conclusionInFlight;
    if (existing != null) {
      return existing;
    }
    late final Future<bool> operation;
    operation = _concludeSession().whenComplete(() {
      if (identical(_conclusionInFlight, operation)) {
        _conclusionInFlight = null;
      }
    });
    _conclusionInFlight = operation;
    return operation;
  }

  Future<bool> _concludeSession() async {
    if (!_ownsSession) return false;
    final workout = state.activeWorkout;
    if (workout == null) {
      return false;
    }

    _draftWritesOpen = false;
    state = state.copyWith(isLoading: true, clearError: true);
    var progressionCommitted = false;

    try {
      if (onSaveIsolatedSession != null) {
        await _draftWriteTail;
        if (!_ownsSession) return false;
        if (_lastDraftWriteError != null) {
          throw StateError(
            'Training draft is not saved yet. Retry before finishing.',
          );
        }
        await onSaveIsolatedSession!(workout);
        if (mounted) state = SessionState();
        return true;
      }
      await _draftWriteTail;
      if (!_ownsSession) return false;
      if (_lastDraftWriteError != null) {
        throw StateError(
          'Training draft is not saved yet. Retry before finishing.',
        );
      }
      final repository = _ref.read(databaseRepositoryProvider);
      await _ref
          .read(todayWorkoutGatewayProvider)
          .concludeWorkoutSession(workout);
      progressionCommitted = true;
      await _clearDraftIfUnchanged(repository, workout);
      if (!_ownsSession) return true; // Committed for the original account.
      state = SessionState();
      _ref.invalidate(todayWorkoutSummaryProvider);
      _ref.invalidate(progressAnalyticsOverviewProvider);
      if (_initialOwner != null) {
        unawaited(
          _ref.read(syncControllerProvider.notifier).synchronizeWithRecovery(),
        );
      }
      return true;
    } catch (error) {
      if (!_ownsSession) return progressionCommitted;
      if (progressionCommitted) {
        state = SessionState(errorMessage: error.toString());
        _ref.invalidate(todayWorkoutSummaryProvider);
      } else {
        _draftWritesOpen = true;
        state = SessionState(
          activeWorkout: workout,
          errorMessage: error.toString(),
        );
        _queueDraftSave(workout);
      }
      return false;
    }
  }

  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void retryDraftSave() {
    final snapshot = _lastDraftSnapshot ?? state.activeWorkout;
    if (snapshot == null) return;
    _lastDraftWriteError = null;
    state = state.copyWith(clearDraftError: true);
    _queueDraftSave(snapshot);
  }

  void _updateCurrentExerciseSet(
    int setIndex,
    SessionSetState Function(SessionSetState current) update,
  ) {
    final workout = state.activeWorkout;
    if (!_acceptsMutations || workout == null) {
      return;
    }

    final exerciseIndex = workout.currentExerciseIndex;
    final currentExercise = workout.exercises[exerciseIndex];
    if (setIndex < 0 || setIndex >= currentExercise.sets.length) {
      return;
    }

    final updatedSets = [...currentExercise.sets];
    updatedSets[setIndex] = update(updatedSets[setIndex]);

    final updatedExercises = [...workout.exercises];
    updatedExercises[exerciseIndex] = currentExercise.copyWith(
      sets: updatedSets,
    );

    _setActiveWorkout(
      workout.copyWith(exercises: updatedExercises),
      preserveLoading: false,
    );
  }

  void _updateCurrentExercise(
    ExerciseSessionState Function(ExerciseSessionState exercise) update,
  ) {
    final workout = state.activeWorkout;
    if (!_acceptsMutations || workout == null) {
      return;
    }
    final exerciseIndex = workout.currentExerciseIndex;
    final updatedExercises = [...workout.exercises];
    updatedExercises[exerciseIndex] = update(updatedExercises[exerciseIndex]);
    _setActiveWorkout(
      workout.copyWith(exercises: updatedExercises),
      preserveLoading: false,
    );
  }

  void _setActiveWorkout(
    WorkoutSessionState workout, {
    required bool preserveLoading,
  }) {
    state = state.copyWith(
      isLoading: preserveLoading ? state.isLoading : false,
      activeWorkout: workout,
      clearError: true,
    );
    _queueDraftSave(workout);
  }

  void _queueDraftSave(WorkoutSessionState workout) {
    if (!_ownsSession) return;
    if (!_draftWritesOpen ||
        (onSaveIsolatedSession != null && !persistIsolatedDraft)) {
      return;
    }
    final ownerUserId = _ref.read(currentUserIdProvider);
    final repository = _ref.read(databaseRepositoryProvider);
    _lastDraftSnapshot = workout;
    _draftWriteTail = _draftWriteTail
        .then((_) async {
          if (persistIsolatedDraft) {
            await repository.trainingTransaction(() async {
              final current = await repository.fetchActiveSessionDraft(
                workout.instanceId,
                ownerUserId: ownerUserId,
              );
              if (current != _persistedIsolatedDraft) throw FreeDraftConflict();
              await repository.saveActiveSessionDraft(
                workout,
                ownerUserId: ownerUserId,
              );
            });
            _persistedIsolatedDraft = workout;
          } else {
            await repository.saveActiveSessionDraft(
              workout,
              ownerUserId: ownerUserId,
            );
          }
        })
        .then((_) {
          _lastDraftWriteError = null;
          if (mounted) state = state.copyWith(clearDraftError: true);
        })
        .catchError((Object error, StackTrace _) {
          _lastDraftWriteError = error;
          if (mounted) {
            state = state.copyWith(
              draftErrorMessage:
                  'Training draft was not saved. Check device storage and retry.',
            );
          }
        });
  }

  Future<void> _discardDraft(String instanceId) async {
    _draftWritesOpen = false;
    try {
      await _draftWriteTail;
      if (!_ownsSession) return;
      final snapshot = state.activeWorkout;
      if (snapshot != null && snapshot.instanceId == instanceId) {
        await _clearDraftIfUnchanged(
          _ref.read(databaseRepositoryProvider),
          snapshot,
        );
      }
    } finally {
      _draftWritesOpen = true;
    }
  }

  Future<void> _clearDraftIfUnchanged(
    DatabaseRepository repository,
    WorkoutSessionState expected,
  ) => repository.trainingTransaction(() async {
    final current = await repository.fetchActiveSessionDraft(
      expected.instanceId,
      ownerUserId: _initialOwner,
    );
    if (current == expected) {
      await repository.clearActiveSessionDraft(
        expected.instanceId,
        ownerUserId: _initialOwner,
      );
    }
  });

  bool get _ownsSession =>
      mounted && _ref.read(currentUserIdProvider) == _initialOwner;
  bool get _acceptsMutations =>
      _ownsSession && !state.isLoading && _conclusionInFlight == null;

  ExerciseSessionState _withResolvedCurrentSet(ExerciseSessionState exercise) {
    if (exercise.sets.isEmpty) {
      return exercise;
    }
    final firstIncomplete = exercise.sets.indexWhere(
      (set) => !_isResolved(set),
    );
    if (firstIncomplete == -1) {
      return exercise.copyWith(
        currentSetIndex: _clampSetIndex(
          exercise.currentSetIndex,
          exercise.sets.length,
        ),
      );
    }
    return exercise.copyWith(
      currentSetIndex: _clampSetIndex(firstIncomplete, exercise.sets.length),
    );
  }

  int _clampSetIndex(int setIndex, int length) {
    if (length <= 0) {
      return 0;
    }
    if (setIndex < 0) {
      return 0;
    }
    if (setIndex >= length) {
      return length - 1;
    }
    return setIndex;
  }

  double? _normalizeRpe(double? value) {
    if (value == null) {
      return null;
    }
    final clamped = value.clamp(0, 10).toDouble();
    return (clamped * 2).round() / 2;
  }

  bool _isResolved(SessionSetState set) => set.isCompleted || set.isSkipped;
}
