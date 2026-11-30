@TestOn('browser')
library;

import 'package:fittin_v2/src/data/sync/sync_models.dart';
import 'package:fittin_v2/src/data/web_local_store.dart';
import 'package:fittin_v2/src/data/web_progress_repository.dart';
import 'package:fittin_v2/src/domain/models/progress_photo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'photo removal and its sync queue share ownership and rollback',
    () async {
      final db = await WebLocalStore.open(
        databaseName: 'photo_removal_${DateTime.now().microsecondsSinceEpoch}',
      );
      addTearDown(db.close);
      final repo = WebProgressRepository(db);
      final photo = ProgressPhoto(
        photoId: 'qa',
        timestamp: DateTime(2026),
        filePath: 'qa-only',
      );
      await repo.saveProgressPhoto(photo, ownerUserId: 'first');
      await expectLater(
        repo.saveProgressPhoto(
          photo.copyWith(label: 'other'),
          ownerUserId: 'other',
        ),
        throwsStateError,
      );
      await expectLater(
        repo.deleteProgressPhoto('qa', ownerUserId: 'other'),
        throwsStateError,
      );
      await expectLater(
        db.runInTransaction<void>(
          [WebStoreNames.progressPhotos, WebStoreNames.syncQueue],
          () async {
            await repo.deleteProgressPhoto('qa', ownerUserId: 'first');
            throw StateError('interrupted before commit');
          },
        ),
        throwsStateError,
      );
      expect(await repo.fetchProgressPhotos(ownerUserId: 'first'), [photo]);
      final key = '${SyncEntityTypes.progressPhoto}:qa';
      expect(
        (await db.getRecord(WebStoreNames.syncQueue, key))?['operationType'],
        SyncOperationTypes.upsert,
      );
      await repo.deleteProgressPhoto('qa', ownerUserId: 'first');
      expect(await repo.fetchProgressPhotos(ownerUserId: 'first'), isEmpty);
      expect(
        (await db.getRecord(WebStoreNames.syncQueue, key))?['operationType'],
        SyncOperationTypes.delete,
      );
    },
  );
}
