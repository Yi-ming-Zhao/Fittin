// Run via tool/verify_gzclp_workbook_replay.py, which reads the workbook.
import 'dart:convert';
import 'dart:io';

import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/rule_engine.dart';
import 'package:flutter_test/flutter_test.dart';

String _scheme(SetScheme stage) {
  final sets = stage.sets.where((s) => s.kind == 'working').toList();
  return '${sets.length}x${sets.first.targetReps}${sets.last.isAmrap ? "+" : ""}';
}

void main() {
  test('replay formula-derived prescriptions from the checked-in workbook', () {
    final plan = RuleEngine.parseTemplate(
      File('assets/plans/gzclp_4day_12week.json').readAsStringSync(),
    );
    final rows =
        jsonDecode(Platform.environment['FITTIN_WORKBOOK_ROWS']!) as List;
    final weeks = <int>{};
    int loads = 0, schemes = 0, replayed = 0;
    for (final row in rows.cast<Map<String, dynamic>>()) {
      final ex = plan.findExerciseById(row['ex'] as String);
      final stage = ex.stages
          .where(
            (s) =>
                _scheme(s) == row['stage'] &&
                s.engineConfig['requiresEnteredLoad'] != true,
          )
          .firstOrNull;
      // A personally edited scheme or a text-only reset prompt is not a
      // numeric example of a prescribed transition.
      if (stage == null || row['weight'] is! num || row['load'] is! num) {
        continue;
      }
      final load = (row['weight'] as num).toDouble();
      final work = stage.sets.where((s) => s.kind == 'working').toList();
      final reps = (row['reps'] as List).cast<int?>();
      final state = TrainingState(
        workoutId: 'sheet',
        exerciseId: ex.id,
        exerciseName: ex.name,
        baseWeight: load,
        currentStageId: stage.id,
      );
      final log = ExerciseLog(
        exerciseId: ex.id,
        exerciseName: ex.name,
        stageId: stage.id,
        sets: [
          for (int i = 0; i < work.length; i++)
            SetLog(
              role: 'working',
              targetReps: work[i].targetReps,
              completedReps: reps[i] ?? 0,
              targetWeight: load,
              weight: load,
              isCompleted: reps[i] != null,
              isSkipped: reps[i] == null,
            ),
        ],
      );
      final next = RuleEngine.evaluateStage(
        state,
        log,
        stage,
        roundingIncrement: ex.roundingIncrement,
      );
      final reason = "4D Week ${row['week']} → next, ${ex.name}";
      if (row['calcLoad'] == true) {
        expect(next.baseWeight, row['load'], reason: reason);
        loads++;
      }
      if (row['calcStage'] == true) {
        expect(
          _scheme(ex.stageById(next.currentStageId)),
          row['next'],
          reason: reason,
        );
        schemes++;
      }
      replayed++;
      weeks.add(row['week'] as int);
    }
    // Prevent an empty or accidentally truncated export from passing.
    expect(replayed, greaterThanOrEqualTo(125));
    expect(loads, greaterThanOrEqualTo(100));
    expect(schemes, greaterThanOrEqualTo(100));
    expect(weeks.length, greaterThanOrEqualTo(8));
    // ignore: avoid_print
    print(
      'Replayed $replayed sessions: $loads formula weights, $schemes formula schemes.',
    );
  });
}
