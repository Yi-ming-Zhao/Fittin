import 'models/custom_exercise.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'models/workout_log.dart';

class PersonalTrainingFile {
  static String encode(
    List<WorkoutLog> logs, {
    List<CustomExerciseDefinition> exercises = const [],
  }) => jsonEncode({
    'format': 'fittin.strength-history',
    'version': 2,
    'customExercises': exercises.map((e) => e.toJson()).toList(),
    'workouts': logs.map((e) => e.toJson()).toList(),
  });

  static List<WorkoutLog> decode(String text) => readBundle(text).logs;
  static ({List<WorkoutLog> logs, List<CustomExerciseDefinition> definitions})
  readBundle(String text) {
    final raw = jsonDecode(text);
    if (raw is! Map ||
        raw['format'] != 'fittin.strength-history' ||
        ![1, 2].contains(raw['version']) ||
        raw['workouts'] is! List ||
        (raw['workouts'] as List).length > 50000) {
      throw const FormatException('Unsupported strength history');
    }
    final result = <WorkoutLog>[];
    final ids = <String>{};
    for (final item in raw['workouts'] as List) {
      final log = WorkoutLog.fromJson(Map<String, dynamic>.from(item as Map));
      if (log.logId.isEmpty ||
          !ids.add(log.logId) ||
          log.exercises.length > 512) {
        throw const FormatException('Invalid workout identity or size');
      }
      for (final e in log.exercises) {
        if (e.sets.length > 2000 ||
            e.sets.any(
              (s) =>
                  !s.weight.isFinite ||
                  s.weight < 0 ||
                  s.completedReps < 0 ||
                  (s.isSkipped && s.isCompleted),
            )) {
          throw const FormatException('Invalid recorded set');
        }
      }
      result.add(log);
    }
    final defs = <CustomExerciseDefinition>[], keys = <String>{};
    if (raw['version'] == 2) {
      final items = raw['customExercises'];
      if (items is! List || items.length > 10000) {
        throw const FormatException('Invalid exercise list');
      }
      for (final item in items) {
        final def = CustomExerciseDefinition.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
        if (!keys.add(def.id)) {
          throw const FormatException('Duplicate exercise');
        }
        defs.add(def);
      }
    }
    return (logs: result, definitions: defs);
  }

  // Imported history never acquires control over an active plan, and an ID
  // supplied in a file cannot overwrite another account's global log ID.
  static WorkoutLog detached(WorkoutLog log, String? owner) {
    final key = sha256
        .convert(utf8.encode(jsonEncode([owner, log.logId])))
        .toString();
    return log.copyWith(
      logId: 'import:$key',
      instanceId: 'imported:$key',
      preConclusionSnapshot: null,
      postConclusionSnapshot: null,
    );
  }

  static String importedExerciseId(CustomExerciseDefinition d, String? owner) =>
      'user-exercise:${sha256.convert(utf8.encode(jsonEncode([owner, d.toJson()])))}';
  static String csv(List<WorkoutLog> logs) {
    String cell(Object? value) {
      var s = value?.toString() ?? '';
      if (value is String && RegExp(r'^[\s]*[=+@-]').hasMatch(s)) s = "'$s";
      return '"${s.replaceAll('"', '""')}"';
    }

    final rows = <List<Object?>>[
      [
        'date',
        'log_id',
        'exercise_id',
        'exercise',
        'set',
        'role',
        'status',
        'target_kg',
        'actual_kg',
        'target_reps',
        'actual_reps',
        'target_rpe',
        'reported_rpe',
        'display_unit',
        'set_id',
        'outcome',
        'technical_standard',
        'rir',
        'equipment',
        'note',
        'recorded_at',
        'effort_source',
        'drop_targets_json',
        'drop_actuals_json',
      ],
    ];
    for (final log in logs) {
      for (final e in log.exercises) {
        for (final (i, s) in e.sets.indexed) {
          rows.add([
            log.completedAt.toIso8601String(),
            log.logId,
            e.exerciseDefinitionId,
            e.exerciseName,
            i + 1,
            s.role,
            s.isSkipped
                ? 'skipped'
                : s.isCompleted
                ? 'done'
                : 'pending',
            s.targetWeight,
            s.weight,
            s.targetReps,
            s.completedReps,
            s.targetRpe,
            s.completedRpe,
            e.displayLoadUnit,
            s.id,
            s.outcome,
            s.technicalStandard,
            s.repsInReserve,
            s.equipmentContext,
            s.note,
            s.recordedAt?.toIso8601String(),
            s.effortSource,
            jsonEncode(s.dropTargets),
            jsonEncode(s.dropActuals),
          ]);
        }
      }
    }
    return rows.map((r) => r.map(cell).join(',')).join('\r\n');
  }
}
