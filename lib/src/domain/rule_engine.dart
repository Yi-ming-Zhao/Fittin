import 'dart:convert';
import 'package:fittin_v2/src/domain/models/training_max.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';

class RuleEngine {
  /// Evaluate the prescription, not just the targets copied into a log.
  /// A skipped or untouched set can still contain prefilled target reps.
  static TrainingState evaluateStage(
    TrainingState state,
    ExerciseLog log,
    SetScheme stage, {
    required double roundingIncrement,
  }) {
    final metric = stage.engineConfig['completionMetric'];
    if (metric != 'totalWorkReps' && metric != 'lastWorkReps') {
      return evaluateNextWorkout(state, log, stage.rules);
    }
    final sets = log.sets.where((s) => s.role == 'working').toList();
    final done = sets.where((s) => s.isCompleted && !s.isSkipped).toList();
    if (done.isEmpty) return state;
    final prescribed = stage.sets.where((s) => s.kind == 'working').toList();
    final lastThreshold = stage.engineConfig['lastWorkReps'];
    if (prescribed.isEmpty ||
        (metric == 'lastWorkReps' &&
            (lastThreshold is! int || lastThreshold <= 0))) {
      return state;
    }
    final enteredLoad = stage.engineConfig['requiresEnteredLoad'] == true;
    final load = done.last.weight;
    if (!load.isFinite || load < 0 || (enteredLoad && load == 0)) return state;
    final proper = sets.every((set) => _qualityOk(set));
    final achieved =
        proper &&
        (metric == 'totalWorkReps'
            ? done.fold<int>(0, (n, s) => n + s.completedReps) >=
                  prescribed.fold<int>(0, (n, s) => n + s.targetReps)
            : sets.length == prescribed.length &&
                  sets.last.isCompleted &&
                  !sets.last.isSkipped &&
                  sets.last.completedReps >= (lastThreshold as int));
    if (!achieved &&
        enteredLoad &&
        stage.rules.every((r) => r.condition != 'on_failure')) {
      return state;
    }
    final base = state.copyWith(baseWeight: load);
    for (final rule in stage.rules) {
      if (!_conditionMatches(rule.condition, !achieved)) continue;
      final next = _applyActions(base, rule.actions);
      return next.copyWith(
        baseWeight: roundToIncrement(next.baseWeight, roundingIncrement),
      );
    }
    return base;
  }

  /// Parses JSON string to PlanTemplate object.
  static PlanTemplate parseTemplate(String jsonString) {
    final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
    return PlanTemplate.fromJson(jsonMap);
  }

  /// Calculates the next session state based on current state, log, and rules.
  static TrainingState evaluateNextWorkout(
    TrainingState currentState,
    ExerciseLog todayLog,
    List<ProgressionRule> rules,
  ) {
    final workingSets = todayLog.sets.where((set) => set.role == 'working');
    final hasFailed = workingSets.any(
      (set) =>
          !set.isCompleted ||
          set.isSkipped ||
          !_qualityOk(set) ||
          set.completedReps < set.targetReps ||
          (set.completedRpe != null &&
              set.targetRpe != null &&
              set.completedRpe! > set.targetRpe!),
    );

    // 2. Evaluate rules
    for (final rule in rules) {
      if (_conditionMatches(rule.condition, hasFailed)) {
        return _applyActions(currentState, rule.actions);
      }
    }

    // Return unmodified state if no matching rule is found
    return currentState;
  }

  static bool _qualityOk(SetLog s) =>
      !{'failed', 'missed', 'partial', 'assisted'}.contains(s.outcome) &&
      s.technicalStandard != 'not-met';

  static bool _conditionMatches(String condition, bool hasFailed) {
    // A simplified condition evaluator.
    if (condition == 'on_failure' && hasFailed) return true;
    if (condition == 'on_success' && !hasFailed) return true;

    // Support variables like '${failed_sets} == 0' or '${failed_sets} > 0'
    if (condition.contains('\${failed_sets} == 0') && !hasFailed) return true;
    if (condition.contains('\${failed_sets} > 0') && hasFailed) return true;

    return false;
  }

  static TrainingState _applyActions(
    TrainingState state,
    List<RuleAction> actions,
  ) {
    double newWeight = state.baseWeight;
    String newStageId = state.currentStageId;

    for (final action in actions) {
      switch (action.type) {
        case 'ADD_WEIGHT':
          newWeight += (action.amount ?? 0.0);
          break;
        case 'MULTIPLY_WEIGHT':
          newWeight *= (action.multiplier ?? 1.0);
          break;
        case 'JUMP_TO_STAGE':
          if (action.targetStageId != null) {
            newStageId = action.targetStageId!;
          }
          break;
        case 'STAY_STAGE':
          // keep the same stage
          break;
      }
    }

    return state.copyWith(baseWeight: newWeight, currentStageId: newStageId);
  }
}
