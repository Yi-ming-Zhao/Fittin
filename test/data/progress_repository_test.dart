import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:fittin_v2/src/data/models/body_metric_collection.dart';
import 'package:fittin_v2/src/data/models/sync_queue_collection.dart';
import 'package:fittin_v2/src/data/progress_repository.dart';
import 'package:fittin_v2/src/data/sync/sync_models.dart';
import 'package:fittin_v2/src/domain/models/body_metric.dart';
import 'package:fittin_v2/src/domain/models/progress_photo.dart';

import '../support/isar_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Isar isar;
  late Directory directory;
  late ProgressRepository repository;

  setUp(() async {
    final testStore = await openTestIsar('progress_repository_test');
    isar = testStore.isar;
    directory = testStore.directory;
    repository = ProgressRepository(isar);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  test(
    'claimLocalDataForUser migrates progress data and queues sync',
    () async {
      await repository.saveBodyMetric(
        BodyMetric(
          metricId: 'metric-local',
          timestamp: DateTime(2026, 3, 19, 10),
          weightKg: 82.5,
        ),
      );
      await repository.saveProgressPhoto(
        ProgressPhoto(
          photoId: 'photo-local',
          timestamp: DateTime(2026, 3, 19, 11),
          filePath: '/tmp/progress.jpg',
          label: 'Front',
        ),
      );

      await repository.claimLocalDataForUser('user-123');

      final metrics = await repository.fetchBodyMetrics(
        ownerUserId: 'user-123',
      );
      final photos = await repository.fetchProgressPhotos(
        ownerUserId: 'user-123',
      );
      final metricCollection = await isar.bodyMetricCollections
          .filter()
          .metricIdEqualTo('metric-local')
          .findFirst();
      final photoCollection = await isar.progressPhotoCollections
          .filter()
          .photoIdEqualTo('photo-local')
          .findFirst();
      final metricQueue = await isar.syncQueueCollections.getByQueueKey(
        '${SyncEntityTypes.bodyMetric}:metric-local',
      );
      final photoQueue = await isar.syncQueueCollections.getByQueueKey(
        '${SyncEntityTypes.progressPhoto}:photo-local',
      );

      expect(metrics, hasLength(1));
      expect(photos, hasLength(1));
      expect(metricCollection?.ownerUserId, 'user-123');
      expect(metricCollection?.syncStatusKey, SyncStatusKeys.pendingUpload);
      expect(photoCollection?.ownerUserId, 'user-123');
      expect(photoCollection?.syncStatusKey, SyncStatusKeys.pendingUpload);
      expect(metricQueue?.ownerUserId, 'user-123');
      expect(photoQueue?.ownerUserId, 'user-123');
    },
  );

  test(
    'deleteBodyMetric marks soft delete and keeps sync queue entry',
    () async {
      await repository.saveBodyMetric(
        BodyMetric(
          metricId: 'metric-delete',
          timestamp: DateTime(2026, 3, 19, 12),
          weightKg: 80,
        ),
        ownerUserId: 'user-123',
      );

      await expectLater(
        repository.deleteBodyMetric('metric-delete', ownerUserId: 'other-user'),
        throwsA(isA<StateError>()),
      );
      final untouched = await isar.bodyMetricCollections
          .filter()
          .metricIdEqualTo('metric-delete')
          .findFirst();
      expect(untouched?.deletedAt, isNull);
      final metric = (await repository.fetchBodyMetrics(
        ownerUserId: 'user-123',
      )).single;
      await expectLater(
        repository.saveBodyMetric(metric, ownerUserId: 'other-user'),
        throwsStateError,
      );

      await repository.deleteBodyMetric(
        'metric-delete',
        ownerUserId: 'user-123',
      );

      final visibleMetrics = await repository.fetchBodyMetrics(
        ownerUserId: 'user-123',
      );
      final collection = await isar.bodyMetricCollections
          .filter()
          .metricIdEqualTo('metric-delete')
          .findFirst();
      final queue = await isar.syncQueueCollections.getByQueueKey(
        '${SyncEntityTypes.bodyMetric}:metric-delete',
      );

      expect(visibleMetrics, isEmpty);
      expect(collection?.deletedAt, isNotNull);
      expect(collection?.syncStatusKey, SyncStatusKeys.pendingDelete);
      expect(queue?.operationType, SyncOperationTypes.delete);
    },
  );

  test(
    'photo deletion checks ownership, queues the delete once, and does not transfer deleted local photos on login',
    () async {
      final photo = ProgressPhoto(
        photoId: 'test-photo',
        timestamp: DateTime(2026),
        filePath: 'qa-local',
      );
      await repository.saveProgressPhoto(photo, ownerUserId: 'first');
      await expectLater(
        repository.saveProgressPhoto(
          photo.copyWith(label: 'other'),
          ownerUserId: 'other',
        ),
        throwsStateError,
      );
      await expectLater(
        repository.deleteProgressPhoto(photo.photoId, ownerUserId: 'other'),
        throwsStateError,
      );
      expect(await repository.fetchProgressPhotos(ownerUserId: 'first'), [
        photo,
      ]);
      await repository.deleteProgressPhoto(photo.photoId, ownerUserId: 'first');
      await repository.deleteProgressPhoto(photo.photoId, ownerUserId: 'first');
      final row = await isar.progressPhotoCollections.getByPhotoId(
        photo.photoId,
      );
      expect(row!.version, 2);
      final queue = await isar.syncQueueCollections.getByQueueKey(
        '${SyncEntityTypes.progressPhoto}:${photo.photoId}',
      );
      expect(queue?.operationType, SyncOperationTypes.delete);
      await repository.saveProgressPhoto(
        photo.copyWith(photoId: 'local-photo'),
      );
      await repository.deleteProgressPhoto('local-photo', ownerUserId: null);
      await repository.claimLocalDataForUser('other');
      expect(
        (await isar.progressPhotoCollections.getByPhotoId(
          'local-photo',
        ))?.ownerUserId,
        isNull,
      );
    },
  );
}
