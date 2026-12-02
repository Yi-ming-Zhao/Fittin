import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/workout_session_editing.dart';

class FreeDraftConflict extends StateError {
  FreeDraftConflict()
    : super('Free training draft changed. Reopen it before saving.');
}

/// A free session uses a single draft slot per account. Never consume that
/// slot or replace a saved log if another window has already moved on.
Future<void> completeFreeSession(
  DatabaseRepository repository,
  WorkoutSessionState recorded, {
  required String? owner,
}) => repository.trainingTransaction(() async {
  final scope = 'free:${owner ?? 'local'}';
  if (recorded.instanceId != scope) throw StateError('Account changed.');
  final id = 'free:${recorded.workoutId}';
  final draft = await repository.fetchActiveSessionDraft(
    scope,
    ownerUserId: owner,
  );
  final existing = await repository.fetchWorkoutLogById(id, ownerUserId: owner);
  if (existing != null) {
    return; // A completed record may already have been edited.
  }
  if (draft != recorded) throw FreeDraftConflict();
  final log = WorkoutLog(
    logId: id,
    instanceId: scope,
    workoutId: recorded.workoutId,
    workoutName: recorded.workoutName,
    dayLabel: '',
    completedAt: DateTime.now(),
    startedAt: recorded.startedAt,
    exercises: const [],
  );
  await repository.logWorkout(
    applySessionToHistory(log, recorded),
    ownerUserId: owner,
  );
  await repository.clearActiveSessionDraft(scope, ownerUserId: owner);
});
