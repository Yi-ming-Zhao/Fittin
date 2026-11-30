import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/seeds/gzclp_seed.dart';
import 'package:fittin_v2/src/data/seeds/seed_utils.dart';
import 'package:fittin_v2/src/domain/models/training_max.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/rule_engine.dart';
import 'package:fittin_v2/src/domain/program_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Start!I21: measured 5RM drives T1, main T2 uses T1, independent accessories use confirmed loads',
    () async {
      final template = await GzclpSeed.loadTemplate();
      final states = buildStarterStatesForTemplate(
        template,
        trainingMaxProfile: const TrainingMaxProfile({
          'squat': 120,
          'bench': 100,
          'deadlift': 140,
          'overhead_press': 50,
        }),
        startingLoadOverridesKg: const {
          'day1-barbell-row': 27.5,
          'day2-close-grip-bench': 35,
        },
      );
      final loads = {for (final s in states) s.exerciseId: s.baseWeight};
      expect(loads['day2-bench'], 85);
      expect(loads['day4-bench'], 60);
      expect(loads['day1-barbell-row'], 27.5);
      expect(loads['day2-close-grip-bench'], 35);
      expect(
        template.workouts
            .expand((w) => w.exercises)
            .map((e) => e.initialBaseWeight),
        everyElement(0),
      );
    },
  );

  test(
    'four-day workbook volume, misses, final-set gate and measured resets',
    () async {
      final template = await GzclpSeed.loadTemplate();
      TrainingState record(
        String id,
        String stageId,
        List<int?> reps,
        double load, {
        double? actual,
      }) {
        final exercise = template.findExerciseById(id);
        final stage = exercise.stageById(stageId);
        final sets = stage.sets.where((s) => s.kind == 'working').toList();
        final state = TrainingState(
          workoutId: 'test',
          exerciseId: id,
          exerciseName: exercise.name,
          baseWeight: load,
          currentStageId: stageId,
        );
        return RuleEngine.evaluateStage(
          state,
          ExerciseLog(
            exerciseId: id,
            exerciseName: exercise.name,
            stageId: stageId,
            sets: [
              for (int i = 0; i < sets.length; i++)
                SetLog(
                  role: 'working',
                  targetReps: sets[i].targetReps,
                  completedReps: reps[i] ?? sets[i].targetReps,
                  targetWeight: load,
                  weight: actual ?? load,
                  isCompleted: reps[i] != null,
                  isSkipped: reps[i] == null,
                ),
            ],
          ),
          stage,
          roundingIncrement: exercise.roundingIncrement,
        );
      }

      expect(record('day1-squat', 't1-3x5', [4, 5, 6], 135).baseWeight, 140);
      expect(record('day2-bench', 't1-3x5', [4, 5, 6], 85).baseWeight, 87.5);
      final miss = record('day1-squat', 't1-3x5', [5, 5, 4], 135);
      expect([miss.currentStageId, miss.baseWeight], ['t1-4x3', 135]);
      expect(
        record('day1-squat', 't1-4x3', [3, 3, 3, 2], 135).currentStageId,
        't1-5x2',
      );
      final retest = record('day1-squat', 't1-5x2', [2, 2, 2, 2, 1], 135);
      expect([retest.currentStageId, retest.baseWeight], ['t1-retest', 0]);
      expect(
        record('day1-squat', 't1-retest', [5], 0).currentStageId,
        't1-retest',
      );
      expect(
        record('day1-squat', 't1-retest', [4], 0, actual: 150).currentStageId,
        't1-retest',
      );
      final restart = record('day1-squat', 't1-retest', [5], 0, actual: 150);
      expect([restart.currentStageId, restart.baseWeight], ['t1-3x5', 127.5]);
      expect(
        record('day1-barbell-row', 't2-3x10', [9, 10, 11], 50).baseWeight,
        52.5,
      );
      expect(
        record('day1-barbell-row', 't2-3x10', [10, 10, 9], 50).currentStageId,
        't2-3x8',
      );
      expect(
        record('day1-barbell-row', 't2-3x8', [8, 8, 7], 50).currentStageId,
        't2-3x6',
      );
      expect(
        record('day1-barbell-row', 't2-3x6', [6, 6, 5], 50).currentStageId,
        't2-restart',
      );
      final t2restart = record(
        'day1-barbell-row',
        't2-restart',
        [10, 10, 10],
        0,
        actual: 35,
      );
      expect(
        [t2restart.currentStageId, t2restart.baseWeight],
        ['t2-3x10', 37.5],
      );
      expect(
        record('day1-bicep-curls', 't3-4x12', [12, 12, 12, 17], 20).baseWeight,
        20,
      );
      expect(
        record('day1-bicep-curls', 't3-4x12', [12, 12, 12, 18], 20).baseWeight,
        25,
      );
      expect(
        record('day1-squat', 't1-3x5', [null, null, null], 135).currentStageId,
        't1-3x5',
      );
      expect(
        record('day1-squat', 't1-3x5', [5, 5, null], 135).currentStageId,
        't1-4x3',
      );
    },
  );

  test(
    'recording skips warmup guidance and restores the same edited work set',
    () async {
      final template = await GzclpSeed.loadTemplate();
      final states = GzclpSeed.buildStarterStates(template);
      final instance = StoredTrainingInstance(
        instanceId: 'demo',
        templateId: template.id,
        currentWorkoutIndex: 0,
        states: states,
      );
      final preview = const LinearProgramEngine().buildSession(
        template: template,
        instance: instance,
        workout: template.workouts.first,
        stateByExerciseId: {for (final s in states) s.exerciseId: s},
      );
      final e = preview.exercises.first;
      final oldDraft = preview.copyWith(
        exercises: [
          e.copyWith(
            currentSetIndex: 4,
            sets: [
              ...e.sets.take(4),
              e.sets[4].copyWith(weight: 47.5, isCompleted: true),
              ...e.sets.skip(5),
            ],
          ),
        ],
      );
      final clean = oldDraft.workingSetsOnly();
      final oldDuringRetestWeek = instance.copyWith(
        engineState: {'microcycleGeneration': 12},
      );
      expect(
        LinearProgramEngine.scheduledRetestStage(
          template,
          oldDuringRetestWeek,
          template.workouts.first,
        ),
        isNull,
      );
      final prescribed = const LinearProgramEngine().conclude(
        template: template,
        instance: instance,
        session: clean.copyWith(
          exercises: [
            clean.exercises.single.copyWith(
              isSubstituted: true,
              sets: [
                for (final s in clean.exercises.single.sets)
                  s.copyWith(weight: 35, isCompleted: true),
              ],
            ),
          ],
        ),
        stateByExerciseId: {for (final s in states) s.exerciseId: s},
      );
      expect(
        prescribed.updatedStates.first.baseWeight,
        states.first.baseWeight,
      );
      expect(clean.exercises.single.sets.length, 3);
      expect(clean.exercises.single.currentSetIndex, 1);
      final selected = clean.exercises.single.sets[1];
      expect(selected.id, e.sets[4].id);
      expect(selected.weight, 47.5);
      expect(selected.isCompleted, isTrue);
      expect(clean.workingSetsOnly(), same(clean));
    },
  );
}
