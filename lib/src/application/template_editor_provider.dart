import 'package:uuid/uuid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import 'package:fittin_v2/src/application/sync_refresh_provider.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/local/local_plan_repository.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/template_validation.dart';
import 'app_locale_provider.dart';
import 'auth_provider.dart';
import 'dart:convert';
import '../data/remote/supabase_remote_repository.dart';
import '../domain/plan_table.dart';
import '../domain/exercise_library.dart';

final templateLibraryProvider = FutureProvider<List<StoredTemplateRecord>>((
  ref,
) async {
  ref.watch(syncRefreshProvider);
  final repository = ref.watch(localPlanRepositoryProvider);
  await repository.ensureDefaultProgramSeeded();
  return repository.fetchTemplates();
});

final templateEditorProvider =
    StateNotifierProvider<TemplateEditorNotifier, TemplateEditorState>((ref) {
      ref.watch(currentUserIdProvider);
      return TemplateEditorNotifier(ref);
    });

class TemplateEditorState {
  TemplateEditorState({
    this.isLoading = false,
    this.isSaving = false,
    this.sourceTemplate,
    this.draft,
    this.validationErrors = const [],
    this.errorMessage,
    this.infoMessage,
    this.conflict,
  });

  final bool isLoading;
  final bool isSaving;
  final StoredTemplateRecord? sourceTemplate;
  final PlanTemplate? draft;
  final List<String> validationErrors;
  final String? errorMessage;
  final String? infoMessage;
  final PlanEditConflict? conflict;

  TemplateEditorState copyWith({
    bool? isLoading,
    bool? isSaving,
    StoredTemplateRecord? sourceTemplate,
    PlanTemplate? draft,
    List<String>? validationErrors,
    String? errorMessage,
    String? infoMessage,
    bool clearError = false,
    bool clearInfo = false,
    PlanEditConflict? conflict,
  }) {
    return TemplateEditorState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      sourceTemplate: sourceTemplate ?? this.sourceTemplate,
      draft: draft ?? this.draft,
      validationErrors: validationErrors ?? this.validationErrors,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      infoMessage: clearInfo ? null : infoMessage ?? this.infoMessage,
      conflict: conflict ?? this.conflict,
    );
  }
}

class TemplateEditorNotifier extends StateNotifier<TemplateEditorState> {
  TemplateEditorNotifier(this._ref) : super(TemplateEditorState());

  final _past = <PlanTemplate>[], _future = <PlanTemplate>[];
  bool get canUndo => _past.isNotEmpty && !state.isSaving;
  bool get canRedo => _future.isNotEmpty && !state.isSaving;
  void travel(bool back) {
    final from = back ? _past : _future,
        to = back ? _future : _past,
        current = state.draft;
    if (current == null || state.isSaving || from.isEmpty) return;
    to.add(current);
    final next = from.removeLast();
    state = state.copyWith(
      draft: next,
      validationErrors: TemplateValidation.validate(next).errors,
      clearError: true,
      clearInfo: true,
    );
  }

  final Ref _ref;
  bool get _isChinese => _ref.read(appLocaleProvider) == AppLocale.zh;

  DatabaseRepository get _repository => _ref.read(databaseRepositoryProvider);
  LocalPlanRepository get _localPlanRepository =>
      _ref.read(localPlanRepositoryProvider);

  Future<void> loadTemplate(String templateId) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearInfo: true,
      validationErrors: const [],
    );

    try {
      final plans = _localPlanRepository;
      await _repository.ensureDefaultProgramSeeded();
      if (!mounted) return;
      final record = await plans.fetchStoredTemplate(templateId);
      if (!mounted) return;
      if (record == null) {
        throw StateError('Template not found: $templateId');
      }
      _past.clear();
      _future.clear();
      final normalizedTemplate = _normalizeTemplateForEditing(record.template);
      state = TemplateEditorState(
        sourceTemplate: record,
        draft: normalizedTemplate,
        validationErrors: TemplateValidation.validate(
          normalizedTemplate,
        ).errors,
      );
    } catch (error) {
      if (!mounted) return;
      state = TemplateEditorState(errorMessage: error.toString());
    }
  }

  void createBlankTemplate() {
    _past.clear();
    _future.clear();
    final template = _blankTemplate();
    state = TemplateEditorState(
      draft: template,
      validationErrors: TemplateValidation.validate(template).errors,
    );
  }

  void updateTemplateName(String value) {
    _updateDraft((draft) => draft.copyWith(name: value));
  }

  void updateTemplateDescription(String value) {
    _updateDraft((draft) => draft.copyWith(description: value));
  }

  void updateScheduleMode(String value) {
    _updateDraft((draft) => draft.copyWith(scheduleMode: value));
  }

  void addWorkout() {
    _updateDraft((draft) {
      final workouts = _workoutsOf(draft);
      var dayNumber = workouts.length + 1;
      while (workouts.any((day) => day.dayLabel == 'D$dayNumber')) {
        dayNumber++;
      }
      return _copyWithWorkouts(draft, [
        ...workouts,
        _newWorkout(dayNumber: dayNumber),
      ]);
    });
  }

  void duplicateWorkout(int workoutIndex) {
    _updateDraft((draft) {
      final workouts = [..._workoutsOf(draft)];
      final source = workouts[workoutIndex];
      workouts.insert(workoutIndex + 1, _duplicateWorkout(source));
      return _copyWithWorkouts(draft, workouts);
    });
  }

  void duplicatePhase(String id) {
    _updateDraft((draft) {
      final i = draft.phases.indexWhere((p) => p.id == id);
      if (i < 0 || draft.engineFamily != 'legacy' || draft.isPeriodized) {
        return draft;
      }
      final p = draft.phases[i];
      final copy = p.copyWith(
        id: _newId('phase'),
        name: '${p.name} ${_isChinese ? "副本" : "Copy"}',
        workouts: [
          for (final w in p.workouts)
            w.copyWith(
              id: _newId('workout'),
              exercises: [for (final e in w.exercises) _forkPhaseExercise(e)],
            ),
        ],
      );
      return draft.copyWith(
        phases: [
          ...draft.phases.take(i + 1),
          copy,
          ...draft.phases.skip(i + 1),
        ],
      );
    });
  }

  Exercise _forkPhaseExercise(Exercise exercise) {
    final ids = {for (final s in exercise.stages) s.id: _newId('stage')};
    return exercise.copyWith(
      id: _newId('exercise'),
      stages: [
        for (final s in exercise.stages)
          s.copyWith(
            id: ids[s.id]!,
            rules: [
              for (final rule in s.rules)
                rule.copyWith(
                  actions: [
                    for (final action in rule.actions)
                      action.copyWith(
                        targetStageId:
                            ids[action.targetStageId] ?? action.targetStageId,
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }

  void removeWorkout(int workoutIndex) {
    _updateDraft((draft) {
      final workouts = [..._workoutsOf(draft)]..removeAt(workoutIndex);
      return _copyWithWorkouts(draft, workouts);
    });
  }

  void moveWorkout(int workoutIndex, int offset) {
    _updateDraft((draft) {
      final workouts = [..._workoutsOf(draft)];
      final targetIndex = workoutIndex + offset;
      if (targetIndex < 0 || targetIndex >= workouts.length) {
        return draft;
      }
      final workout = workouts.removeAt(workoutIndex);
      workouts.insert(targetIndex, workout);
      return _copyWithWorkouts(draft, workouts);
    });
  }

  void updateWorkoutName(int workoutIndex, String value) {
    _updateWorkout(workoutIndex, (workout) => workout.copyWith(name: value));
  }

  void updateWorkoutDayLabel(int workoutIndex, String value) {
    _updateWorkout(
      workoutIndex,
      (workout) => workout.copyWith(dayLabel: value),
    );
  }

  void updateWorkoutDuration(int workoutIndex, int value) {
    _updateWorkout(
      workoutIndex,
      (workout) =>
          workout.copyWith(estimatedDurationMinutes: value < 1 ? 1 : value),
    );
  }

  void addExercise(int workoutIndex) {
    _updateWorkout(
      workoutIndex,
      (workout) =>
          workout.copyWith(exercises: [...workout.exercises, _newExercise()]),
    );
  }

  void appendTable(
    String dayId,
    List<PlanTableRow> rows,
    ExerciseLibrary library,
  ) {
    final draft = state.draft;
    if (draft == null || rows.isEmpty) return;
    final index = draft.workouts.indexWhere((d) => d.id == dayId);
    if (index < 0) throw StateError('Day changed');
    _updateWorkout(
      index,
      (w) => w.copyWith(
        exercises: [
          ...w.exercises,
          for (final row in rows)
            (() {
              final known = library.findKnown(name: row.name);
              final exercise = _newExercise();
              return exercise.copyWith(
                exerciseId: known?.id ?? exercise.id,
                name: row.name,
                restSeconds: row.rest,
                initialBaseWeight: row.kg,
                stages: [
                  exercise.stages.first.copyWith(
                    engineConfig: {
                      ...exercise.stages.first.engineConfig,
                      'loadSource': 'fixedBase',
                    },
                    sets: [
                      for (var i = 0; i < row.sets; i++)
                        SetDefinition(
                          targetReps: row.reps,
                          intensity: 1,
                          targetRpe: row.rpe,
                        ),
                    ],
                  ),
                ],
              );
            })(),
        ],
      ),
    );
  }

  void duplicateExercise(int workoutIndex, int exerciseIndex) {
    _updateWorkout(workoutIndex, (workout) {
      final exercises = [...workout.exercises];
      exercises.insert(
        exerciseIndex + 1,
        _duplicateExercise(exercises[exerciseIndex]),
      );
      return workout.copyWith(exercises: exercises);
    });
  }

  void removeExercise(int workoutIndex, int exerciseIndex) {
    _updateWorkout(workoutIndex, (workout) {
      final exercises = [...workout.exercises]..removeAt(exerciseIndex);
      return workout.copyWith(exercises: exercises);
    });
  }

  void moveExercise(int workoutIndex, int exerciseIndex, int offset) {
    _updateWorkout(workoutIndex, (workout) {
      final exercises = [...workout.exercises];
      final targetIndex = exerciseIndex + offset;
      if (targetIndex < 0 || targetIndex >= exercises.length) {
        return workout;
      }
      final exercise = exercises.removeAt(exerciseIndex);
      exercises.insert(targetIndex, exercise);
      return workout.copyWith(exercises: exercises);
    });
  }

  void updateExerciseName(int workoutIndex, int exerciseIndex, String value) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(name: value),
    );
  }

  void updateExerciseMovementId(
    int workoutIndex,
    int exerciseIndex,
    String value,
  ) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(exerciseId: value),
    );
  }

  void updateExerciseTier(int workoutIndex, int exerciseIndex, String value) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(tier: value),
    );
  }

  void updateExerciseRestSeconds(
    int workoutIndex,
    int exerciseIndex,
    int value,
  ) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(restSeconds: value < 0 ? 0 : value),
    );
  }

  void updateExerciseBaseWeight(
    int workoutIndex,
    int exerciseIndex,
    double value,
  ) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(initialBaseWeight: value < 0 ? 0 : value),
    );
  }

  void updateExerciseLoadUnit(
    int workoutIndex,
    int exerciseIndex,
    String value,
  ) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(loadUnit: value),
    );
  }

  void updateExerciseEquipmentType(
    int workoutIndex,
    int exerciseIndex,
    String value,
  ) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(equipmentType: value),
    );
  }

  void updateExerciseTrainingMaxLift(
    int workoutIndex,
    int exerciseIndex,
    String? value,
  ) {
    _updateExercise(
      workoutIndex,
      exerciseIndex,
      (exercise) => exercise.copyWith(trainingMaxLift: value),
    );
  }

  void toggleBackoff(int wi, int ei, int si, bool on) {
    _updateStage(wi, ei, si, (stage) {
      final config = {...stage.engineConfig}..remove('topSetBackoff');
      if (on) config['topSetBackoff'] = '88-90/v1';
      return stage.copyWith(engineConfig: config);
    });
  }

  void addStage(int workoutIndex, int exerciseIndex) {
    _updateExercise(workoutIndex, exerciseIndex, (exercise) {
      return exercise.copyWith(stages: [...exercise.stages, _newStage()]);
    });
  }

  void duplicateStage(int workoutIndex, int exerciseIndex, int stageIndex) {
    _updateExercise(workoutIndex, exerciseIndex, (exercise) {
      final stages = [...exercise.stages];
      stages.insert(stageIndex + 1, _duplicateStage(stages[stageIndex]));
      return exercise.copyWith(stages: stages);
    });
  }

  void removeStage(int workoutIndex, int exerciseIndex, int stageIndex) {
    _updateExercise(workoutIndex, exerciseIndex, (exercise) {
      final stages = [...exercise.stages]..removeAt(stageIndex);
      return exercise.copyWith(stages: stages);
    });
  }

  void moveStage(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int offset,
  ) {
    _updateExercise(workoutIndex, exerciseIndex, (exercise) {
      final stages = [...exercise.stages];
      final targetIndex = stageIndex + offset;
      if (targetIndex < 0 || targetIndex >= stages.length) {
        return exercise;
      }
      final stage = stages.removeAt(stageIndex);
      stages.insert(targetIndex, stage);
      return exercise.copyWith(stages: stages);
    });
  }

  void updateStageName(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String value,
  ) {
    _updateStage(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      (stage) => stage.copyWith(name: value),
    );
  }

  void addSet(int workoutIndex, int exerciseIndex, int stageIndex) {
    _updateStage(workoutIndex, exerciseIndex, stageIndex, (stage) {
      return stage.copyWith(sets: [...stage.sets, _newSetDefinition()]);
    });
  }

  void duplicateSet(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
  ) {
    _updateStage(workoutIndex, exerciseIndex, stageIndex, (stage) {
      final sets = [...stage.sets];
      sets.insert(setIndex + 1, sets[setIndex]);
      return stage.copyWith(sets: sets);
    });
  }

  void removeSet(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
  ) {
    _updateStage(workoutIndex, exerciseIndex, stageIndex, (stage) {
      final sets = [...stage.sets]..removeAt(setIndex);
      return stage.copyWith(sets: sets);
    });
  }

  void moveSet(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    int offset,
  ) {
    _updateStage(workoutIndex, exerciseIndex, stageIndex, (stage) {
      final sets = [...stage.sets];
      final targetIndex = setIndex + offset;
      if (targetIndex < 0 || targetIndex >= sets.length) {
        return stage;
      }
      final set = sets.removeAt(setIndex);
      sets.insert(targetIndex, set);
      return stage.copyWith(sets: sets);
    });
  }

  void updateSetTargetReps(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    int value,
  ) {
    _updateSet(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      setIndex,
      (set) => set.copyWith(targetReps: value < 1 ? 1 : value),
    );
  }

  void updateDropTargets(
    int day,
    int exercise,
    int stage,
    int index,
    List<DropSegment> targets,
  ) {
    _updateSet(
      day,
      exercise,
      stage,
      index,
      (s) => s.copyWith(dropTargets: List.unmodifiable(targets)),
    );
  }

  PlanTemplate? get currentDraft => state.draft;

  void updateSetIntensity(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    double value,
  ) {
    _updateSet(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      setIndex,
      (set) => set.copyWith(intensity: value <= 0 ? 0.1 : value),
    );
  }

  void updateSetTargetRpe(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    double? value,
  ) {
    _updateSet(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      setIndex,
      (set) =>
          set.copyWith(targetRpe: value == null ? null : _normalizeRpe(value)),
    );
  }

  void updateSetKind(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    String value,
  ) {
    _updateSet(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      setIndex,
      (set) => set.copyWith(kind: value),
    );
  }

  void updateSetAmrap(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    bool value,
  ) {
    _updateSet(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      setIndex,
      (set) => set.copyWith(isAmrap: value),
    );
  }

  void updateSetType(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    String value,
  ) {
    _updateSet(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      setIndex,
      (set) => set.copyWith(
        setType: value,
        isAmrap: value == SetTypes.amrapSet,
        kind: value == SetTypes.warmupSet ? SetKinds.warmup : SetKinds.working,
      ),
    );
  }

  void addRuleAction(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
  ) {
    _updateRule(workoutIndex, exerciseIndex, stageIndex, condition, (rule) {
      return rule.copyWith(
        actions: [
          ...rule.actions,
          const RuleAction(type: 'STAY_STAGE'),
        ],
      );
    });
  }

  void removeRuleAction(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
    int actionIndex,
  ) {
    _updateRule(workoutIndex, exerciseIndex, stageIndex, condition, (rule) {
      final actions = [...rule.actions]..removeAt(actionIndex);
      return rule.copyWith(actions: actions);
    });
  }

  void updateRuleActionType(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
    int actionIndex,
    String value,
  ) {
    _updateRuleAction(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      condition,
      actionIndex,
      (action) => action.copyWith(
        type: value,
        amount: value == 'ADD_WEIGHT' ? (action.amount ?? 2.5) : null,
        multiplier: value == 'MULTIPLY_WEIGHT'
            ? (action.multiplier ?? 0.9)
            : null,
        targetStageId: value == 'JUMP_TO_STAGE' ? action.targetStageId : null,
      ),
    );
  }

  void updateRuleActionAmount(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
    int actionIndex,
    double value,
  ) {
    _updateRuleAction(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      condition,
      actionIndex,
      (action) => action.copyWith(amount: value),
    );
  }

  void updateRuleActionMultiplier(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
    int actionIndex,
    double value,
  ) {
    _updateRuleAction(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      condition,
      actionIndex,
      (action) => action.copyWith(multiplier: value),
    );
  }

  void updateRuleActionTargetStage(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
    int actionIndex,
    String? value,
  ) {
    _updateRuleAction(
      workoutIndex,
      exerciseIndex,
      stageIndex,
      condition,
      actionIndex,
      (action) => action.copyWith(targetStageId: value),
    );
  }

  Future<StoredTemplateRecord?> saveTemplate({
    bool independentCopy = false,
  }) async {
    final draft = state.draft;
    if (draft == null || state.isSaving) {
      return null;
    }

    final validation = TemplateValidation.validate(draft);
    if (!validation.isValid) {
      state = state.copyWith(
        validationErrors: validation.errors,
        errorMessage: validation.errors.first,
      );
      return null;
    }

    state = state.copyWith(isSaving: true, clearError: true, clearInfo: true);

    try {
      final record = await _localPlanRepository.saveEditedTemplate(
        draft: draft,
        originalTemplateId: independentCopy
            ? null
            : state.sourceTemplate?.template.id,
        editingBase: independentCopy ? null : state.sourceTemplate,
      );
      if (!mounted) return null;
      _ref.invalidate(templateLibraryProvider);
      state = TemplateEditorState(
        sourceTemplate: record,
        draft: record.template,
        validationErrors: const [],
        infoMessage: record.template.id == state.sourceTemplate?.template.id
            ? 'Template updated.'
            : 'Saved as a new template copy.',
      );
      return record;
    } on PlanEditConflict catch (conflict) {
      if (mounted) state = state.copyWith(isSaving: false, conflict: conflict);
      return null;
    } catch (error) {
      if (!mounted) return null;
      state = state.copyWith(isSaving: false, errorMessage: error.toString());
      return null;
    }
  }

  void dismissMessages() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }

  Future<void> inspectCloud() async {
    final local = state.conflict?.latest,
        owner = _ref.read(currentUserIdProvider);
    if (local == null ||
        owner == null ||
        local.ownerUserId != owner ||
        state.isSaving) {
      return;
    }
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final rows = await _ref
          .read(supabaseRemoteRepositoryProvider)
          .fetchRows(table: 'plans', userId: owner);
      if (!mounted) return;
      final row = rows.singleWhere(
        (r) => r['id'] == local.template.id && r['user_id'] == owner,
      );
      final p = PlanTemplate.fromJson(jsonDecode(row['raw_json'] as String));
      if (p.id != local.template.id) throw const FormatException();
      final cloud = StoredTemplateRecord(
        template: p,
        isBuiltIn: false,
        createdAt: local.createdAt,
        lastModifiedAt: DateTime.parse(row['updated_at']),
        instanceCount: local.instanceCount,
        sourceTemplateId: local.sourceTemplateId,
        ownerUserId: owner,
        version: row['version'],
        deletedAt: DateTime.tryParse(row['deleted_at'] ?? ''),
      );
      state = state.copyWith(
        isSaving: false,
        conflict: PlanEditConflict(cloud, cloudRow: row, localAtReview: local),
      );
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          isSaving: false,
          errorMessage: _isChinese
              ? '无法读取云端，草稿仍在。'
              : 'Could not read the cloud copy. Your draft is intact.',
        );
      }
    }
  }

  Future<void> keepBoth() async {
    final conflict = state.conflict,
        draft = state.draft,
        owner = _ref.read(currentUserIdProvider);
    final local = conflict?.localAtReview, row = conflict?.cloudRow;
    if (local == null ||
        draft == null ||
        row == null ||
        owner == null ||
        owner != local.ownerUserId ||
        state.isSaving) {
      return;
    }
    if (!TemplateValidation.validate(draft).isValid) {
      state = state.copyWith(
        errorMessage: _isChinese ? '请先修正草稿中的错误。' : 'Fix draft errors first.',
      );
      return;
    }
    final repo = _repository;
    state = state.copyWith(isSaving: true);
    try {
      final copy = await repo.trainingTransaction(() async {
        await repo.installReviewedPlan(local, row);
        if (draft != local.template) {
          await repo.saveEditedTemplate(
            draft: local.template,
            ownerUserId: owner,
          );
        }
        final saved = await repo.saveEditedTemplate(
          draft: draft,
          ownerUserId: owner,
        );
        if (!mounted) throw StateError('Account changed');
        return saved;
      });
      if (!mounted) return;
      _ref.read(syncRefreshProvider.notifier).state++;
      state = TemplateEditorState(
        sourceTemplate: copy,
        draft: copy.template,
        infoMessage: _isChinese
            ? '草稿已另存；原计划采用查看过的云端版本。'
            : 'Draft saved separately; original restored to reviewed cloud version.',
      );
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          isSaving: false,
          errorMessage: _isChinese
              ? '未能合并，请重新读取版本。'
              : 'Nothing merged. Read the versions again.',
        );
      }
    }
  }

  void _updateDraft(PlanTemplate Function(PlanTemplate draft) transform) {
    final draft = state.draft;
    if (draft == null) {
      return;
    }
    final updated = transform(draft);
    if (updated == draft) return;
    _past.add(draft);
    if (_past.length > 100) _past.removeAt(0);
    _future.clear();
    state = state.copyWith(
      draft: updated,
      validationErrors: TemplateValidation.validate(updated).errors,
      clearError: true,
      clearInfo: true,
    );
  }

  void _updateWorkout(int workoutIndex, Workout Function(Workout) transform) {
    _updateDraft((draft) {
      final workouts = [..._workoutsOf(draft)];
      workouts[workoutIndex] = transform(workouts[workoutIndex]);
      return _copyWithWorkouts(draft, workouts);
    });
  }

  void _updateExercise(
    int workoutIndex,
    int exerciseIndex,
    Exercise Function(Exercise) transform,
  ) {
    _updateWorkout(workoutIndex, (workout) {
      final exercises = [...workout.exercises];
      exercises[exerciseIndex] = transform(exercises[exerciseIndex]);
      return workout.copyWith(exercises: exercises);
    });
  }

  void _updateStage(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    SetScheme Function(SetScheme) transform,
  ) {
    _updateExercise(workoutIndex, exerciseIndex, (exercise) {
      final stages = [...exercise.stages];
      stages[stageIndex] = transform(stages[stageIndex]);
      return exercise.copyWith(stages: stages);
    });
  }

  void _updateSet(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    int setIndex,
    SetDefinition Function(SetDefinition) transform,
  ) {
    _updateStage(workoutIndex, exerciseIndex, stageIndex, (stage) {
      final sets = [...stage.sets];
      sets[setIndex] = transform(sets[setIndex]);
      return stage.copyWith(sets: sets);
    });
  }

  void _updateRule(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
    ProgressionRule Function(ProgressionRule rule) transform,
  ) {
    _updateStage(workoutIndex, exerciseIndex, stageIndex, (stage) {
      final rules = [...stage.rules];
      final ruleIndex = rules.indexWhere((rule) => rule.condition == condition);
      if (ruleIndex == -1) {
        rules.add(
          transform(ProgressionRule(condition: condition, actions: const [])),
        );
      } else {
        rules[ruleIndex] = transform(rules[ruleIndex]);
      }
      return stage.copyWith(rules: rules);
    });
  }

  void _updateRuleAction(
    int workoutIndex,
    int exerciseIndex,
    int stageIndex,
    String condition,
    int actionIndex,
    RuleAction Function(RuleAction action) transform,
  ) {
    _updateRule(workoutIndex, exerciseIndex, stageIndex, condition, (rule) {
      final actions = [...rule.actions];
      if (actionIndex < 0 || actionIndex >= actions.length) {
        return rule;
      }
      actions[actionIndex] = transform(actions[actionIndex]);
      return rule.copyWith(actions: actions);
    });
  }

  List<Workout> _workoutsOf(PlanTemplate template) {
    if (template.phases.isEmpty) {
      return const [];
    }
    return template.workouts;
  }

  PlanTemplate _copyWithWorkouts(
    PlanTemplate template,
    List<Workout> workouts,
  ) {
    if (template.phases.isEmpty) {
      return template.copyWith(
        phases: [
          Phase(
            id: _newId('phase'),
            name: _isChinese ? '主要阶段' : 'Main Phase',
            workouts: workouts,
          ),
        ],
      );
    }
    // Screen indices refer to the flattened list. Preserve phase boundaries
    // when editing a late day; a moved day across a boundary exchanges slots.
    final owner = {
      for (final (i, p) in template.phases.indexed)
        for (final w in p.workouts) w.id: i,
    };
    final sizes = List<int>.filled(template.phases.length, 0);
    var preceding = 0;
    for (final w in workouts) {
      preceding = owner[w.id] ?? preceding;
      sizes[preceding]++;
    }
    var offset = 0;
    final next = <Phase>[];
    for (final (i, p) in template.phases.indexed) {
      next.add(
        p.copyWith(workouts: workouts.sublist(offset, offset + sizes[i])),
      );
      offset += sizes[i];
    }
    return template.copyWith(phases: next);
  }

  PlanTemplate _blankTemplate() {
    return PlanTemplate(
      id: _newId('template'),
      name: _isChinese ? '自定义计划' : 'Custom Plan',
      description: '',
      scheduleMode: PlanScheduleModes.linear,
      phases: [
        Phase(
          id: _newId('phase'),
          name: _isChinese ? '主要阶段' : 'Main Phase',
          workouts: [_newWorkout()],
        ),
      ],
    );
  }

  PlanTemplate _normalizeTemplateForEditing(PlanTemplate template) {
    return template.copyWith(
      scheduleMode: template.resolvedScheduleMode,
      phases: [
        for (final phase in template.phases)
          phase.copyWith(
            workouts: [
              for (final workout in phase.workouts)
                workout.copyWith(
                  exercises: [
                    for (final exercise in workout.exercises)
                      exercise.copyWith(
                        loadUnit:
                            LoadUnits.supported.contains(exercise.loadUnit)
                            ? exercise.loadUnit
                            : LoadUnits.kg,
                        equipmentType: _normalizeEquipmentType(
                          exercise.equipmentType,
                        ),
                        stages: [
                          for (final stage in exercise.stages)
                            stage.copyWith(
                              sets: [
                                for (final set in stage.sets)
                                  set.copyWith(
                                    setType: set.resolvedSetType,
                                    targetRpe: set.targetRpe == null
                                        ? null
                                        : _normalizeRpe(set.targetRpe!),
                                    kind:
                                        set.resolvedSetType ==
                                            SetTypes.warmupSet
                                        ? SetKinds.warmup
                                        : SetKinds.working,
                                    isAmrap:
                                        set.resolvedSetType ==
                                        SetTypes.amrapSet,
                                  ),
                              ],
                            ),
                        ],
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }

  Workout _newWorkout({int dayNumber = 1}) {
    return Workout(
      id: _newId('workout'),
      name: _isChinese ? '训练日 $dayNumber' : 'Workout $dayNumber',
      dayLabel: 'D$dayNumber',
      estimatedDurationMinutes: 45,
      exercises: [_newExercise()],
    );
  }

  Workout _duplicateWorkout(Workout workout) {
    return workout.copyWith(
      id: _newId('workout'),
      name: '${workout.name} ${_isChinese ? '副本' : 'Copy'}',
      exercises: [
        for (final exercise in workout.exercises) _duplicateExercise(exercise),
      ],
    );
  }

  Exercise _newExercise() {
    return Exercise(
      id: _newId('exercise'),
      exerciseId: 'custom_exercise',
      name: _isChinese ? '新动作' : 'New Exercise',
      initialBaseWeight: 20,
      tier: 'T2',
      restSeconds: 120,
      loadUnit: LoadUnits.kg,
      equipmentType: EquipmentTypes.general,
      stages: [_newStage()],
    );
  }

  Exercise _duplicateExercise(Exercise exercise) {
    return _forkPhaseExercise(
      exercise,
    ).copyWith(name: '${exercise.name} ${_isChinese ? '副本' : 'Copy'}');
  }

  SetScheme _newStage() {
    return SetScheme(
      id: _newId('stage'),
      name: _isChinese ? '基础组' : 'Base sets',
      sets: [
        _newSetDefinition(kind: 'warmup', intensity: 0.6),
        _newSetDefinition(kind: 'working'),
      ],
      rules: [
        const ProgressionRule(
          condition: 'on_success',
          actions: [RuleAction(type: 'STAY_STAGE')],
        ),
        const ProgressionRule(
          condition: 'on_failure',
          actions: [RuleAction(type: 'STAY_STAGE')],
        ),
      ],
    );
  }

  SetScheme _duplicateStage(SetScheme stage) {
    return stage.copyWith(
      id: _newId('stage'),
      name: '${stage.name} ${_isChinese ? '副本' : 'Copy'}',
    );
  }

  SetDefinition _newSetDefinition({
    String kind = SetKinds.working,
    String? setType,
    double intensity = 1,
  }) {
    return SetDefinition(
      targetReps: kind == SetKinds.warmup ? 5 : 10,
      intensity: intensity,
      targetRpe: kind == SetKinds.warmup ? null : 7,
      kind: kind,
      setType:
          setType ??
          (kind == SetKinds.warmup ? SetTypes.warmupSet : SetTypes.straightSet),
      isAmrap: setType == SetTypes.amrapSet,
    );
  }

  String _newId(String prefix) {
    return '$prefix-${const Uuid().v4()}';
  }

  String _normalizeEquipmentType(String value) {
    const supported = {
      EquipmentTypes.general,
      EquipmentTypes.barbell,
      EquipmentTypes.dumbbell,
      EquipmentTypes.machine,
      EquipmentTypes.cable,
      EquipmentTypes.bodyweight,
    };
    return supported.contains(value) ? value : EquipmentTypes.general;
  }

  double _normalizeRpe(double value) {
    final clamped = value.clamp(0, 10).toDouble();
    return (clamped * 2).round() / 2;
  }
}
