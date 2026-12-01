import 'package:fittin_v2/src/domain/plan_documents.dart';
import 'package:fittin_v2/src/domain/top_set_backoff.dart';
import 'dart:ui';
import 'package:fittin_v2/src/presentation/widgets/clip_drawing.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/domain/gym_rack.dart';
import 'package:fittin_v2/src/domain/personal_training_file.dart';
import 'package:fittin_v2/src/domain/plan_table.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/custom_exercise.dart';
import 'package:fittin_v2/src/domain/exercise_library.dart';
import 'package:fittin_v2/src/application/advanced_analytics_provider.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import '../support/fake_today_workout_gateway.dart';
import 'package:fittin_v2/src/application/exercise_library_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'frame overlay measures in video pixels, not square normalized coordinates',
    () {
      expect(
        ClipDrawing.degrees([
          const Offset(0, 0),
          const Offset(0, 1),
          const Offset(1, 0),
        ], const Size(200, 100)),
        closeTo(63.43495, 0.001),
      );
      expect(
        ClipDrawing.degrees([
          Offset.zero,
          Offset.zero,
          Offset.zero,
        ], const Size(200, 100)),
        isNull,
      );
    },
  );
  test(
    'frozen top set uses reported effort, ignores missing effort or a substituted lift',
    () {
      final w = fakeWorkoutSessionState, ex = w.exercises.first;
      final session = w.copyWith(
        prescription: {
          'workout': {
            'exercises': [
              {
                'id': ex.id,
                'roundingIncrement': 0.5,
                'stages': [
                  {
                    'id': ex.stageId,
                    'engineConfig': {'topSetBackoff': '88-90/v1'},
                  },
                ],
              },
            ],
          },
        },
      );
      ExerciseSessionState rated(double? r) => ex.copyWith(
        sets: [
          ex.sets.first.copyWith(
            weight: 100,
            completedRpe: r,
            effortSource: 'self',
          ),
        ],
      );
      expect(backoffFor(session, rated(9), 0), 88);
      expect(backoffFor(session, rated(8.5), 0), 90);
      expect(backoffFor(session, rated(null), 0), isNull);
      expect(
        backoffFor(session, rated(9).copyWith(isSubstituted: true), 0),
        isNull,
      );
    },
  );
  test(
    'print is inert and calendar export covers exactly the selected local date',
    () {
      final plan = fakePlanTemplate.copyWith(name: '<script>alert(1)</script>');
      expect(PlanDocuments.printable(plan, true), contains('&lt;script&gt;'));
      expect(PlanDocuments.printable(plan, true), isNot(contains('<script>')));
      final day = plan.workouts.first.copyWith(name: '深蹲,训练;日');
      final ics = PlanDocuments.calendarDay(
        plan,
        day,
        DateTime(2028, 2, 29),
        DateTime.utc(2027),
      );
      expect(ics, contains('DTSTART;VALUE=DATE:20280229'));
      expect(ics, contains('DTEND;VALUE=DATE:20280301'));
      expect(ics, contains(r'深蹲\,训练\;日'));
    },
  );
  const set = SetLog(
    id: 's',
    role: 'working',
    targetReps: 5,
    completedReps: 5,
    targetWeight: 105,
    weight: 100,
    isCompleted: true,
    targetRpe: 8,
  );
  final workout = WorkoutLog(
    logId: 'source',
    instanceId: 'instance',
    workoutId: 'day',
    workoutName: 'Training',
    dayLabel: 'D1',
    completedAt: DateTime.utc(2026),
    exercises: [
      const ExerciseLog(
        exerciseId: 'slot',
        exerciseDefinitionId: 'user-exercise:row',
        exerciseName: '=formula',
        stageId: 's',
        sets: [set],
      ),
    ],
  );
  test(
    'export preserves actual and missing effort, import identities are owner scoped',
    () {
      final decoded = PersonalTrainingFile.decode(
        PersonalTrainingFile.encode([workout]),
      ).single;
      expect(decoded, workout);
      expect(
        PersonalTrainingFile.detached(decoded, 'a').logId,
        isNot(PersonalTrainingFile.detached(decoded, 'b').logId),
      );
      expect(
        PersonalTrainingFile.detached(decoded, 'a'),
        PersonalTrainingFile.detached(decoded, 'a'),
      );
      expect(PersonalTrainingFile.csv([workout]), contains("'=formula"));
      expect(
        () => PersonalTrainingFile.decode(
          PersonalTrainingFile.encode([workout, workout]),
        ),
        throwsFormatException,
      );
    },
  );
  test('mixed bar and plates use finite pairs and collars', () {
    final rack = GymRack(
      name: 'A',
      bar: 45,
      barUnit: LoadUnits.lbs,
      unit: LoadUnits.kg,
      collarEach: 0.25,
      stock: {20: 2, 5: 1},
    );
    final result = rack.load(61, LoadUnits.kg);
    expect(result.actual, closeTo(60.91165665, 1e-8));
    expect(result.layout.platesPerSide.single.weight, 20);
    expect(rack.load(1000, LoadUnits.kg).actual, result.actual);
  });
  test(
    'pasted spreadsheet maps columns, preserves quoted names, rejects a bad batch',
    () {
      final rows = PlanTable.parse(
        PlanTable.text('kg,动作,次数,组数,休息,RPE\n60,"Press, seated",8,3,90,7.5'),
      );
      expect(rows.single, (
        name: 'Press, seated',
        sets: 3,
        reps: 8,
        kg: 60.0,
        rest: 90,
        rpe: 7.5,
      ));
      expect(
        () => PlanTable.parse(PlanTable.text('squat\t3\t0\t60')),
        throwsFormatException,
      );
    },
  );
  test(
    'resolved groups preserve old identities and workout draft metadata',
    () {
      final e = fakeWorkoutSessionState.exercises.first;
      final edited = e.copyWith(
        exerciseId: 'row',
        sets: [
          e.sets.first.copyWith(
            performedExerciseId: 'squat',
            equipmentContext: 'A',
          ),
          e.sets.last,
        ],
      );
      final restored = WorkoutSessionState.fromJson(
        jsonDecode(
              jsonEncode(
                fakeWorkoutSessionState.copyWith(
                  exercises: [edited],
                  restEndsAt: DateTime.utc(2026),
                ),
              ),
            )
            as Map<String, dynamic>,
      );
      expect(
        restored.exercises.single.recordedGroups.map((g) => g.exerciseId),
        ['squat', 'row'],
      );
      expect(restored.restEndsAt, DateTime.utc(2026));
    },
  );
  test(
    'custom primary and secondary muscles count; unknown remains visible',
    () async {
      const item = ExerciseCatalogItem(
        id: 'user-exercise:row',
        nameEn: 'Row',
        nameZhCn: '划船',
        movement: ExerciseMovement.kneeDominant,
        equipment: ExerciseEquipment.machine,
        loadSemantics: ExerciseLoadSemantics.machineStack,
        primaryMuscles: [ExerciseMuscle.quadriceps],
        secondaryMuscles: [ExerciseMuscle.glutes],
        tags: [],
        roundingIncrementKg: 1,
        isBuiltIn: false,
      );
      final lib = await ExerciseLibraryLoader().load();
      final load = aggregateMuscleLoad(
        logs: [workout],
        exerciseLibrary: lib,
        catalog: [item],
      );
      expect(
        load.forMuscle(ExerciseMuscle.quadriceps)?.weightedCompletedSets,
        1,
      );
      expect(load.forMuscle(ExerciseMuscle.glutes)?.weightedCompletedSets, 0.5);
      expect(
        aggregateMuscleLoad(
          logs: [workout],
          exerciseLibrary: lib,
        ).unclassifiedSets,
        1,
      );
      expect(set.copyWith(outcome: 'assisted').comparableRecord, false);
    },
  );
}
