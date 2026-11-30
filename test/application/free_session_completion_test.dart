import 'package:fittin_v2/src/application/services/free_session_completion.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fake_today_workout_gateway.dart';
import '../support/in_memory_database_repository.dart';

void main() {
  test(
    'free completion is idempotent and never consumes a newer draft',
    () async {
      final db = InMemoryDatabaseRepository();
      final original = fakeWorkoutSessionState.copyWith(
        instanceId: 'free:local',
      );
      final next = original.copyWith(workoutId: 'new-day');
      await db.saveActiveSessionDraft(next);
      await expectLater(
        completeFreeSession(db, original, owner: null),
        throwsStateError,
      );
      expect(await db.fetchActiveSessionDraft(original.instanceId), next);
      expect(
        await db.fetchWorkoutLogById('free:${original.workoutId}'),
        isNull,
      );
      await db.saveActiveSessionDraft(original);
      await completeFreeSession(db, original, owner: null);
      final saved = await db.fetchWorkoutLogById('free:${original.workoutId}');
      expect(saved, isNotNull);
      expect(await db.fetchActiveSessionDraft(original.instanceId), isNull);
      await db.saveActiveSessionDraft(next);
      await completeFreeSession(db, original, owner: null);
      expect(await db.fetchWorkoutLogById('free:${original.workoutId}'), saved);
      expect(await db.fetchActiveSessionDraft(original.instanceId), next);
    },
  );
}
