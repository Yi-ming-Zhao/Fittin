import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:isar/isar.dart';
import 'package:fittin_v2/src/data/models/app_state_collection.dart';
import 'package:fittin_v2/src/data/models/instance_collection.dart';
import 'package:fittin_v2/src/data/models/sync_queue_collection.dart';
import 'package:fittin_v2/src/data/models/template_collection.dart';
import 'package:fittin_v2/src/data/models/workout_log_collection.dart';
import 'package:fittin_v2/src/data/models/user_content_collection.dart';
import 'package:fittin_v2/src/data/seeds/built_in_seed_coordinator.dart';
import 'package:fittin_v2/src/data/seeds/gzclp_seed.dart';
import 'package:fittin_v2/src/data/seeds/jacked_and_tan_seed.dart';
import 'package:fittin_v2/src/data/seeds/powerbuilding_4day_12week_seed.dart';
import 'package:fittin_v2/src/data/seeds/tsa_intermediate_seed.dart';
import 'package:fittin_v2/src/data/sync/sync_models.dart';
import 'package:fittin_v2/src/data/agent_transaction_context.dart';
import 'package:fittin_v2/src/data/seeds/seed_utils.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/domain/one_rep_max.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_max.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/models/user_content.dart';
import 'package:fittin_v2/src/domain/user_content_validation.dart';
import 'package:fittin_v2/src/domain/plan_start_load_review.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';
import 'package:uuid/uuid.dart';

class DatabaseRepository {
  static const _activeStateKey = 'active-instance-selection';
  static const _localeStateKey = 'app-locale';
  static const _analyticsFormulaStateKey = 'analytics-formula';
  static const _glassOpacityKey = 'glass-opacity';
  static const _kgBarWeightKey = 'kg-bar-weight';
  static const _lbBarWeightKey = 'lb-bar-weight';
  static const _deviceIdStateKey = 'device-id';
  static const _homeDisplayNameKey = 'home-display-name';
  static const _homeMilestonesLastSeenAtKey = 'home-milestones-last-seen-at';
  static const _activeSessionDraftKey = 'active-session-draft';
  static const _syncCursorKey = 'sync-cursor';
  final Isar? _isar;

  Isar? get isar => _isar;

  DatabaseRepository([this._isar]);

  Isar get _database {
    final isar = _isar;
    if (isar == null) {
      throw StateError('This repository instance is not backed by Isar.');
    }
    return isar;
  }

  Future<T> _write<T>(Future<T> Function() operation) {
    if (Zone.current[agentTransactionZoneKey] == true) {
      return operation();
    }
    return _database.writeTxn(operation);
  }

  Future<void> ensureDefaultProgramSeeded() async {
    await ensureBuiltInTemplateSeeds(
      fetchSeedVersion: () =>
          _fetchStringState(builtInTemplateSeedVersionStateKey),
      saveSeedVersion: (version) =>
          _saveStringState(builtInTemplateSeedVersionStateKey, version),
      templateExists: _hasStoredBuiltInTemplate,
      syncTemplate: (seed) => _syncBuiltInTemplate(
        templateId: seed.templateId,
        loadTemplate: seed.loadTemplate,
      ),
    );
    await _purgeLegacyBuiltInInstanceIfNeeded(GzclpSeed.instanceId);
    await _purgeLegacyBuiltInInstanceIfNeeded(JackedAndTanSeed.instanceId);
    await _purgeLegacyBuiltInInstanceIfNeeded(TsaIntermediateSeed.instanceId);
    await _purgeLegacyBuiltInInstanceIfNeeded(
      Powerbuilding4Day12WeekSeed.instanceId,
    );

    final activeInstanceId = await fetchActiveInstanceId();
    final activeInstance = activeInstanceId == null
        ? null
        : await fetchInstance(activeInstanceId);
    if (activeInstanceId != null && activeInstance == null) {
      await clearActiveInstanceId();
    }
  }

  // ---------- Templates ---------- //

  Future<void> saveTemplate(
    PlanTemplate template, {
    bool isBuiltIn = false,
    String? sourceTemplateId,
    String? ownerUserId,
    String? syncStatus,
    String? deviceId,
  }) async {
    final Map<String, dynamic> templateJson = template.toJson();
    final String serialized = jsonEncode(templateJson);
    final existing = await _database.templateCollections.getByTemplateId(
      template.id,
    );

    final collection = TemplateCollection()
      ..editingBaseVersion = existing?.syncStatusKey == SyncStatusKeys.synced
          ? existing!.version
          : existing?.editingBaseVersion ?? 0
      ..templateId = template.id
      ..name = template.name
      ..description = template.description
      ..isBuiltIn = existing?.isBuiltIn ?? isBuiltIn
      ..sourceTemplateId = existing?.sourceTemplateId ?? sourceTemplateId
      ..ownerUserId = existing?.ownerUserId ?? ownerUserId
      ..createdAt = existing?.createdAt ?? DateTime.now()
      ..lastModifiedAt = DateTime.now()
      ..deletedAt = null
      ..lastSyncedAt = existing?.lastSyncedAt
      ..version = (existing?.version ?? 0) + 1
      ..syncStatusKey =
          syncStatus ?? _defaultSyncStatus(ownerUserId ?? existing?.ownerUserId)
      ..lastModifiedByDeviceId = deviceId ?? existing?.lastModifiedByDeviceId
      ..rawJsonPayload = serialized;

    await _write(() async {
      await _database.templateCollections.putByTemplateId(collection);
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.template,
      entityId: template.id,
      ownerUserId: collection.ownerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: collection.syncStatusKey,
    );
  }

  Future<PlanTemplate?> fetchTemplate(String templateId) async {
    final collection = await _database.templateCollections.getByTemplateId(
      templateId,
    );
    if (collection == null) return null;
    return PlanTemplate.fromJson(jsonDecode(collection.rawJsonPayload));
  }

  Future<StoredTemplateRecord?> fetchStoredTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final collection = await _database.templateCollections.getByTemplateId(
      templateId,
    );
    if (collection == null) {
      return null;
    }
    if (!_templateVisibleToUser(collection, ownerUserId)) {
      return null;
    }
    final instanceCount = await _instanceCountForTemplate(
      templateId,
      ownerUserId: ownerUserId,
    );
    return _toStoredTemplateRecord(collection, instanceCount);
  }

  Future<List<StoredTemplateRecord>> fetchTemplates({
    String? ownerUserId,
  }) async {
    final collections = await _database.templateCollections.where().findAll();
    final instances = await _database.instanceCollections.where().findAll();
    final counts = <String, int>{};
    for (final instance in instances) {
      if (instance.deletedAt != null ||
          !_ownerMatches(instance.ownerUserId, ownerUserId)) {
        continue;
      }
      counts.update(
        instance.templateId,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }

    final records = collections
        .where((collection) => _templateVisibleToUser(collection, ownerUserId))
        .map(
          (collection) => _toStoredTemplateRecord(
            collection,
            counts[collection.templateId] ?? 0,
          ),
        )
        .toList();

    records.sort((a, b) {
      if (a.isBuiltIn != b.isBuiltIn) {
        return a.isBuiltIn ? -1 : 1;
      }
      return a.template.name.toLowerCase().compareTo(
        b.template.name.toLowerCase(),
      );
    });
    return records;
  }

  Future<void> deleteTemplate(String templateId, {String? ownerUserId}) async {
    final existing = await _database.templateCollections.getByTemplateId(
      templateId,
    );
    if (existing == null ||
        existing.deletedAt != null ||
        existing.isBuiltIn ||
        !_ownerMatches(existing.ownerUserId, ownerUserId)) {
      throw StateError('Template cannot be deleted.');
    }
    if (await _instanceCountForTemplate(templateId, ownerUserId: ownerUserId) >
        0) {
      throw StateError('A plan with training history cannot be deleted.');
    }
    final instances = await _database.instanceCollections
        .filter()
        .templateIdEqualTo(templateId)
        .ownerUserIdEqualTo(ownerUserId)
        .findAll();
    for (final instance in instances) {
      if (await hasWorkoutHistoryForInstance(
        instance.instanceId,
        ownerUserId: ownerUserId,
      )) {
        throw StateError('A plan with training history cannot be deleted.');
      }
    }
    existing
      ..deletedAt = DateTime.now()
      ..lastModifiedAt = DateTime.now()
      ..version = existing.version + 1
      ..syncStatusKey = SyncStatusKeys.pendingDelete;
    await _write(() async {
      await _database.templateCollections.putByTemplateId(existing);
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.template,
      entityId: templateId,
      ownerUserId: existing.ownerUserId,
      operationType: SyncOperationTypes.delete,
      syncStatus: existing.syncStatusKey,
    );
  }

  Future<PlanTemplate?> fetchTemplateForInstance(String instanceId) async {
    final instance = await fetchInstance(instanceId);
    if (instance == null) {
      return null;
    }
    return fetchTemplate(instance.templateId);
  }

  Future<PlanTemplate> importSharedTemplate(
    PlanTemplate template, {
    String? ownerUserId,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final importedTemplate = template.copyWith(
      id: '${_slugifyTemplateId(template.id)}-imported-$timestamp',
      name: '${template.name} (Imported)',
    );
    await saveTemplate(
      importedTemplate,
      sourceTemplateId: template.id,
      ownerUserId: ownerUserId,
    );
    return importedTemplate;
  }

  Future<StoredTemplateRecord> saveEditedTemplate({
    required PlanTemplate draft,
    String? originalTemplateId,
    String? ownerUserId,
    StoredTemplateRecord? editingBase,
  }) => trainingTransaction(() async {
    final existing = originalTemplateId == null
        ? null
        : await fetchStoredTemplate(
            originalTemplateId,
            ownerUserId: ownerUserId,
          );
    if (editingBase != null &&
        (existing == null ||
            existing.version != editingBase.version ||
            existing.template != editingBase.template ||
            existing.syncStatus == SyncStatusKeys.conflict)) {
      throw PlanEditConflict(existing);
    }
    final shouldFork =
        existing == null || existing.isBuiltIn || existing.instanceCount > 0;

    final templateToSave = shouldFork
        ? draft.copyWith(
            id: _generatedTemplateId(
              draft.name,
              fallbackSourceId: existing?.template.id ?? draft.id,
            ),
          )
        : draft.copyWith(id: existing.template.id);

    final sourceTemplateId =
        existing?.sourceTemplateId ?? existing?.template.id;

    await saveTemplate(
      templateToSave,
      isBuiltIn: false,
      sourceTemplateId: sourceTemplateId,
      ownerUserId: ownerUserId,
    );

    return (await fetchStoredTemplate(
      templateToSave.id,
      ownerUserId: ownerUserId,
    ))!;
  });

  Future<String?> fetchActiveInstanceId() async {
    return fetchActiveInstanceIdForUser(null);
  }

  /// Called inside the resolution transaction after preserving the local draft.
  Future<void> installReviewedPlan(
    StoredTemplateRecord local,
    Map<String, dynamic> row,
  ) async {
    final id = local.template.id;
    final c = await _database.templateCollections.getByTemplateId(id);
    if (c == null ||
        c.isBuiltIn ||
        c.ownerUserId == null ||
        row['id'] != id ||
        c.ownerUserId != row['user_id'] ||
        local.ownerUserId != c.ownerUserId ||
        c.version != local.version ||
        c.syncStatusKey != SyncStatusKeys.conflict) {
      throw StateError('Plan changed');
    }
    c
      ..rawJsonPayload = row['raw_json'] as String
      ..name = row['name'] as String
      ..description = row['description'] as String? ?? ''
      ..lastModifiedAt = DateTime.parse(row['updated_at'] as String)
      ..version = row['version'] as int
      ..deletedAt = DateTime.tryParse(row['deleted_at'] as String? ?? '')
      ..sourceTemplateId = row['source_plan_id'] as String?
      ..syncStatusKey = SyncStatusKeys.synced
      ..lastSyncedAt = DateTime.now()
      ..lastModifiedByDeviceId = row['last_modified_by_device_id'] as String?;
    await _database.templateCollections.putByTemplateId(c);
    await _database.syncQueueCollections.deleteByQueueKey(
      '${SyncEntityTypes.template}:$id',
    );
  }

  Future<String?> fetchActiveInstanceIdForUser(String? ownerUserId) async {
    final state = await _database.appStateCollections.getByStateKey(
      _scopedStateKey(_activeStateKey, ownerUserId),
    );
    return state?.activeInstanceId;
  }

  Future<void> saveActiveInstanceId(String instanceId) async {
    return saveActiveInstanceIdForUser(instanceId, null);
  }

  Future<void> saveActiveInstanceIdForUser(
    String instanceId,
    String? ownerUserId,
  ) async {
    final existing = await _database.appStateCollections.getByStateKey(
      _scopedStateKey(_activeStateKey, ownerUserId),
    );
    final state = AppStateCollection()
      ..stateKey = _scopedStateKey(_activeStateKey, ownerUserId)
      ..activeInstanceId = instanceId
      ..updatedAt = DateTime.now();
    if (existing != null) {
      state.id = existing.id;
    }

    await _write(() async {
      await _database.appStateCollections.putByStateKey(state);
    });
  }

  Future<void> clearActiveInstanceId() async {
    return clearActiveInstanceIdForUser(null);
  }

  Future<void> clearActiveInstanceIdForUser(String? ownerUserId) async {
    final existing = await _database.appStateCollections.getByStateKey(
      _scopedStateKey(_activeStateKey, ownerUserId),
    );
    if (existing == null) {
      return;
    }

    final state = AppStateCollection()
      ..id = existing.id
      ..stateKey = _scopedStateKey(_activeStateKey, ownerUserId)
      ..updatedAt = DateTime.now();

    await _write(() async {
      await _database.appStateCollections.putByStateKey(state);
    });
  }

  Future<DateTime?> fetchSyncCursor(String ownerUserId, String table) async {
    final value = await _fetchStringState(
      '$_syncCursorKey:$ownerUserId:$table',
    );
    return value == null ? null : DateTime.tryParse(value)?.toUtc();
  }

  Future<void> saveSyncCursor(
    String ownerUserId,
    String table,
    DateTime value,
  ) {
    return _saveStringState(
      '$_syncCursorKey:$ownerUserId:$table',
      value.toUtc().toIso8601String(),
    );
  }

  Future<AppLocale> fetchAppLocale() async {
    final state = await _database.appStateCollections.getByStateKey(
      _localeStateKey,
    );
    return AppLocaleX.fromCode(state?.localeCode);
  }

  Future<void> saveAppLocale(AppLocale locale) async {
    final existing = await _database.appStateCollections.getByStateKey(
      _localeStateKey,
    );
    final state = AppStateCollection()
      ..stateKey = _localeStateKey
      ..localeCode = locale.code
      ..updatedAt = DateTime.now();
    if (existing != null) {
      state.id = existing.id;
      state.activeInstanceId = existing.activeInstanceId;
    }

    await _write(() async {
      await _database.appStateCollections.putByStateKey(state);
    });
  }

  Future<OneRepMaxFormula> fetchAnalyticsFormula() async {
    final state = await _database.appStateCollections.getByStateKey(
      _analyticsFormulaStateKey,
    );
    return OneRepMaxFormulaX.fromKey(state?.analyticsFormulaKey);
  }

  Future<void> saveAnalyticsFormula(OneRepMaxFormula formula) async {
    final existing = await _database.appStateCollections.getByStateKey(
      _analyticsFormulaStateKey,
    );
    final state = existing ?? AppStateCollection();
    state.stateKey = _analyticsFormulaStateKey;
    state.analyticsFormulaKey = formula.key;
    state.updatedAt = DateTime.now();

    await _write(() async {
      await _database.appStateCollections.putByStateKey(state);
    });
  }

  Future<double> fetchGlassOpacity() async {
    final state = await _database.appStateCollections.getByStateKey(
      _glassOpacityKey,
    );
    return state?.glassOpacity ?? 0.3;
  }

  Future<void> saveGlassOpacity(double opacity) async {
    final existing = await _database.appStateCollections.getByStateKey(
      _glassOpacityKey,
    );
    final state = existing ?? AppStateCollection();
    state.stateKey = _glassOpacityKey;
    state.glassOpacity = opacity;
    state.updatedAt = DateTime.now();

    await _write(() async {
      await _database.appStateCollections.putByStateKey(state);
    });
  }

  Future<double> fetchKgBarWeight() async {
    final value = await _fetchStringState(_kgBarWeightKey);
    return double.tryParse(value ?? '') ?? defaultKgBarWeight;
  }

  Future<void> saveKgBarWeight(double value) async {
    await _saveStringState(_kgBarWeightKey, value.toString());
  }

  Future<double> fetchLbBarWeight() async {
    final value = await _fetchStringState(_lbBarWeightKey);
    return double.tryParse(value ?? '') ?? defaultLbBarWeight;
  }

  Future<void> saveLbBarWeight(double value) async {
    await _saveStringState(_lbBarWeightKey, value.toString());
  }

  Future<String?> fetchHomeDisplayName({String? ownerUserId}) async {
    return _fetchStringState(_scopedStateKey(_homeDisplayNameKey, ownerUserId));
  }

  Future<void> saveHomeDisplayName(String value, {String? ownerUserId}) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await clearHomeDisplayName(ownerUserId: ownerUserId);
      return;
    }
    await _saveStringState(
      _scopedStateKey(_homeDisplayNameKey, ownerUserId),
      trimmed,
    );
  }

  Future<void> clearHomeDisplayName({String? ownerUserId}) async {
    await _clearStateByKey(_scopedStateKey(_homeDisplayNameKey, ownerUserId));
  }

  Future<DateTime?> fetchHomeMilestonesLastSeenAt({String? ownerUserId}) async {
    final value = await _fetchStringState(
      _scopedStateKey(_homeMilestonesLastSeenAtKey, ownerUserId),
    );
    return value == null ? null : DateTime.tryParse(value)?.toLocal();
  }

  Future<void> saveHomeMilestonesLastSeenAt(
    DateTime value, {
    String? ownerUserId,
  }) async {
    await _saveStringState(
      _scopedStateKey(_homeMilestonesLastSeenAtKey, ownerUserId),
      value.toUtc().toIso8601String(),
    );
  }

  Future<WorkoutSessionState?> fetchActiveSessionDraft(
    String instanceId, {
    String? ownerUserId,
  }) async {
    final raw = await _fetchStringState(
      _scopedStateKey('$_activeSessionDraftKey:$instanceId', ownerUserId),
    );
    if (raw == null) {
      return null;
    }
    return WorkoutSessionState.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<void> saveActiveSessionDraft(
    WorkoutSessionState draft, {
    String? ownerUserId,
  }) async {
    await _saveStringState(
      _scopedStateKey(
        '$_activeSessionDraftKey:${draft.instanceId}',
        ownerUserId,
      ),
      jsonEncode(draft.toJson()),
    );
  }

  Future<void> clearActiveSessionDraft(
    String instanceId, {
    String? ownerUserId,
  }) async {
    await _clearStateByKey(
      _scopedStateKey('$_activeSessionDraftKey:$instanceId', ownerUserId),
    );
  }

  Future<StoredTrainingInstance?> fetchActiveInstance() async {
    return fetchActiveInstanceForUser(null);
  }

  Future<StoredTrainingInstance?> fetchActiveInstanceForUser(
    String? ownerUserId,
  ) async {
    final activeInstanceId = await fetchActiveInstanceIdForUser(ownerUserId);
    if (activeInstanceId == null) {
      return null;
    }
    final instance = await fetchInstance(activeInstanceId);
    return instance?.ownerUserId == ownerUserId &&
            instance?.engineState['lifecycle'] != 'stopped'
        ? instance
        : null;
  }

  // ---------- Versioned user content ---------- //

  Future<UserContentDocument> saveUserContent(
    UserContentDocument document, {
    int? expectedVersion,
    String? syncStatus,
    String? deviceId,
  }) {
    return _saveUserContent(
      document,
      expectedVersion: expectedVersion,
      syncStatus: syncStatus,
      deviceId: deviceId,
      preserveRemoteVersion: false,
    );
  }

  Future<List<UserContentDocument>> saveUserContentsAtomically(
    List<UserContentDocument> documents, {
    Map<String, int?> expectedVersions = const {},
    String? deviceId,
  }) async {
    for (final document in documents) {
      UserContentValidation.validateDocument(document);
    }
    return _write(
      () => runZoned(() async {
        final saved = <UserContentDocument>[];
        for (final document in documents) {
          saved.add(
            await saveUserContent(
              document,
              expectedVersion: expectedVersions[document.id],
              deviceId: deviceId,
            ),
          );
        }
        return saved;
      }, zoneValues: {agentTransactionZoneKey: true}),
    );
  }

  Future<UserContentDocument> saveRemoteUserContent(
    UserContentDocument document,
  ) {
    return _saveUserContent(
      document,
      expectedVersion: null,
      syncStatus: document.syncStatus,
      deviceId: document.lastModifiedByDeviceId,
      preserveRemoteVersion: true,
    );
  }

  Future<UserContentDocument> _saveUserContent(
    UserContentDocument document, {
    required int? expectedVersion,
    required String? syncStatus,
    required String? deviceId,
    required bool preserveRemoteVersion,
  }) async {
    UserContentValidation.validateDocument(document);
    final key = _userContentKey(document.kind, document.id);
    late UserContentCollection collection;
    await _write(() async {
      final existing = await _database.userContentCollections.getByContentKey(
        key,
      );
      if (existing != null &&
          (existing.kindKey != document.kind.name ||
              (document.ownerUserId != null &&
                  existing.ownerUserId != null &&
                  existing.ownerUserId != document.ownerUserId))) {
        throw StateError('User content identity is already in use.');
      }
      if (expectedVersion != null &&
          (existing?.version ?? 0) != expectedVersion) {
        throw StateError('User content changed before it could be saved.');
      }

      final resolvedOwner = document.ownerUserId ?? existing?.ownerUserId;
      final now = DateTime.now();
      collection = UserContentCollection()
        ..contentKey = key
        ..contentId = document.id
        ..kindKey = document.kind.name
        ..ownerUserId = resolvedOwner
        ..rawJsonPayload = jsonEncode(document.payload)
        ..createdAt = preserveRemoteVersion
            ? document.createdAt
            : existing?.createdAt ?? document.createdAt
        ..lastModifiedAt = preserveRemoteVersion ? document.updatedAt : now
        ..deletedAt = document.deletedAt
        ..lastSyncedAt = document.lastSyncedAt ?? existing?.lastSyncedAt
        ..version = preserveRemoteVersion
            ? document.version
            : (existing?.version ?? 0) + 1
        ..syncStatusKey = syncStatus ?? _defaultSyncStatus(resolvedOwner)
        ..lastModifiedByDeviceId =
            deviceId ??
            document.lastModifiedByDeviceId ??
            existing?.lastModifiedByDeviceId;
      if (existing != null) collection.id = existing.id;
      await _database.userContentCollections.putByContentKey(collection);
      if (collection.syncStatusKey != SyncStatusKeys.synced) {
        await _putSyncQueueItem(
          entityType: SyncEntityTypes.userContent,
          entityId: document.id,
          ownerUserId: collection.ownerUserId,
          operationType: collection.deletedAt == null
              ? SyncOperationTypes.upsert
              : SyncOperationTypes.delete,
        );
      }
    });
    return _userContentFromCollection(collection);
  }

  Future<UserContentDocument?> fetchUserContent(
    String id, {
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    final matches = await _database.userContentCollections
        .filter()
        .contentIdEqualTo(id)
        .findAll();
    for (final collection in matches) {
      if (_ownerMatches(collection.ownerUserId, ownerUserId) &&
          (includeDeleted || collection.deletedAt == null)) {
        return _userContentFromCollection(collection);
      }
    }
    return null;
  }

  Future<UserContentDocument?> fetchUserContentOfKind(
    String id, {
    required UserContentKind kind,
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    final collection = await _database.userContentCollections.getByContentKey(
      _userContentKey(kind, id),
    );
    if (collection == null ||
        !_ownerMatches(collection.ownerUserId, ownerUserId) ||
        (!includeDeleted && collection.deletedAt != null)) {
      return null;
    }
    return _userContentFromCollection(collection);
  }

  Future<List<UserContentDocument>> fetchUserContents(
    UserContentKind kind, {
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    final matches = await _database.userContentCollections
        .filter()
        .kindKeyEqualTo(kind.name)
        .findAll();
    final result = matches
        .where(
          (collection) =>
              _ownerMatches(collection.ownerUserId, ownerUserId) &&
              (includeDeleted || collection.deletedAt == null),
        )
        .map(_userContentFromCollection)
        .toList();
    result.sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    return result;
  }

  Future<void> deleteUserContent(
    String id, {
    required UserContentKind kind,
    String? ownerUserId,
    int? expectedVersion,
  }) async {
    final key = _userContentKey(kind, id);
    await _write(() async {
      final existing = await _database.userContentCollections.getByContentKey(
        key,
      );
      if (existing == null ||
          existing.deletedAt != null ||
          !_ownerMatches(existing.ownerUserId, ownerUserId)) {
        throw StateError('User content is not available.');
      }
      if (expectedVersion != null && existing.version != expectedVersion) {
        throw StateError('User content changed before it could be deleted.');
      }
      existing
        ..deletedAt = DateTime.now()
        ..lastModifiedAt = DateTime.now()
        ..version = existing.version + 1
        ..syncStatusKey = ownerUserId == null
            ? SyncStatusKeys.localOnly
            : SyncStatusKeys.pendingDelete;
      await _database.userContentCollections.putByContentKey(existing);
      await _putSyncQueueItem(
        entityType: SyncEntityTypes.userContent,
        entityId: id,
        ownerUserId: existing.ownerUserId,
        operationType: SyncOperationTypes.delete,
      );
    });
  }

  UserContentDocument _userContentFromCollection(
    UserContentCollection collection,
  ) => UserContentDocument(
    id: collection.contentId,
    kind: UserContentKind.values.byName(collection.kindKey),
    payload: (jsonDecode(collection.rawJsonPayload) as Map)
        .cast<String, dynamic>(),
    ownerUserId: collection.ownerUserId,
    createdAt: collection.createdAt,
    updatedAt: collection.lastModifiedAt,
    deletedAt: collection.deletedAt,
    version: collection.version,
    syncStatus: collection.syncStatusKey,
    lastSyncedAt: collection.lastSyncedAt,
    lastModifiedByDeviceId: collection.lastModifiedByDeviceId,
  );

  String _userContentKey(UserContentKind kind, String id) => '${kind.name}:$id';

  Future<StoredTrainingInstance?> fetchInstanceForTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final collections = await _database.instanceCollections
        .filter()
        .templateIdEqualTo(templateId)
        .findAll();
    final filtered = collections
        .where(
          (collection) =>
              collection.deletedAt == null &&
              _ownerMatches(collection.ownerUserId, ownerUserId),
        )
        .toList();
    if (filtered.isEmpty) {
      return null;
    }

    final activeId = await fetchActiveInstanceIdForUser(ownerUserId);
    filtered.sort(
      (a, b) => a.instanceId == activeId
          ? -1
          : b.instanceId == activeId
          ? 1
          : b.createdAt.compareTo(a.createdAt),
    );
    final collection = filtered.first;
    return StoredTrainingInstance(
      instanceId: collection.instanceId,
      templateId: collection.templateId,
      currentWorkoutIndex: collection.currentWorkoutIndex,
      ownerUserId: collection.ownerUserId,
      trainingMaxProfile: collection.trainingMaxProfileJson == null
          ? TrainingMaxProfile.empty
          : TrainingMaxProfile.fromJson(
              jsonDecode(collection.trainingMaxProfileJson!)
                  as Map<String, dynamic>,
            ),
      engineState: collection.engineStateJson == null
          ? const {}
          : jsonDecode(collection.engineStateJson!) as Map<String, dynamic>,
      states: collection.currentStatesJson
          .map((encoded) => TrainingState.fromJson(jsonDecode(encoded)))
          .toList(),
      createdAt: collection.createdAt,
      updatedAt: collection.lastModifiedAt,
      deletedAt: collection.deletedAt,
      version: collection.version,
      syncStatus: collection.syncStatusKey,
      lastSyncedAt: collection.lastSyncedAt,
      lastModifiedByDeviceId: collection.lastModifiedByDeviceId,
    );
  }

  Future<TrainingMaxSetupRequirement?> activationRequirementForTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    await ensureDefaultProgramSeeded();
    final existingInstance = await fetchInstanceForTemplate(
      templateId,
      ownerUserId: ownerUserId,
    );
    if (existingInstance != null) {
      return null;
    }

    final template = await fetchTemplate(templateId);
    if (template == null || template.requiredTrainingMaxKeys.isEmpty) {
      return null;
    }

    return TrainingMaxSetupRequirement(
      templateId: template.id,
      templateName: template.name,
      liftKeys: template.requiredTrainingMaxKeys,
    );
  }

  Future<StoredTrainingInstance> activateTemplate(
    String templateId, {
    TrainingMaxProfile trainingMaxProfile = TrainingMaxProfile.empty,
    PlanStartLoadReview? planStartLoadReview,
    String? ownerUserId,
  }) async {
    await ensureDefaultProgramSeeded();
    final existingInstance = await fetchInstanceForTemplate(
      templateId,
      ownerUserId: ownerUserId,
    );
    final instance =
        existingInstance ??
        await _createInstanceForTemplate(
          templateId: templateId,
          preferredInstanceId: _defaultInstanceIdForTemplate(
            templateId,
            ownerUserId: ownerUserId,
          ),
          trainingMaxProfile: trainingMaxProfile,
          planStartLoadReview: planStartLoadReview,
          ownerUserId: ownerUserId,
        );
    await saveActiveInstanceIdForUser(instance.instanceId, ownerUserId);
    return instance;
  }

  // ---------- Instances ---------- //

  Future<void> saveInstance(
    StoredTrainingInstance data, {
    String? syncStatus,
    String? deviceId,
  }) async {
    await _saveInstance(
      data,
      syncStatus: syncStatus,
      deviceId: deviceId,
      preserveRemoteVersion: false,
    );
  }

  Future<void> saveRemoteInstance(StoredTrainingInstance data) async {
    await _saveInstance(
      data,
      syncStatus: data.syncStatus,
      preserveRemoteVersion: true,
    );
  }

  Future<StoredTrainingInstance> updateInstanceEngineState({
    required String instanceId,
    required String? ownerUserId,
    required int expectedVersion,
    required Map<String, dynamic> engineState,
    int? currentWorkoutIndex,
    List<TrainingState>? states,
  }) async {
    late InstanceCollection updated;
    await _write(() async {
      final existing = await _database.instanceCollections.getByInstanceId(
        instanceId,
      );
      if (existing == null ||
          existing.deletedAt != null ||
          !_ownerMatches(existing.ownerUserId, ownerUserId) ||
          existing.version != expectedVersion) {
        throw StateError('Training schedule changed. Reload and try again.');
      }
      existing
        ..engineStateJson = jsonEncode(engineState)
        ..currentWorkoutIndex =
            currentWorkoutIndex ?? existing.currentWorkoutIndex
        ..currentStatesJson =
            states?.map((state) => jsonEncode(state.toJson())).toList() ??
            existing.currentStatesJson
        ..lastModifiedAt = DateTime.now()
        ..version = existing.version + 1
        ..syncStatusKey = _defaultSyncStatus(ownerUserId);
      await _database.instanceCollections.putByInstanceId(existing);
      updated = existing;
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.instance,
      entityId: instanceId,
      ownerUserId: ownerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: updated.syncStatusKey,
    );
    return (await fetchInstance(instanceId))!;
  }

  /// Runs related schedule/history changes and their sync entries together.
  Future<T> trainingTransaction<T>(Future<T> Function() operation) => _write(
    () => runZoned(operation, zoneValues: {agentTransactionZoneKey: true}),
  );

  /// A local route and its normally synced summary commit together, while the
  /// route itself remains outside the synchronization queue.
  Future<T> cardioTransaction<T>(Future<T> Function() operation) =>
      trainingTransaction(operation);

  /// CAS lifecycle transition shared by native and Web repositories. The
  /// pointer, old instance, new instance and optional draft deletion commit
  /// together. Restart never reuses a historical instance/log identity.
  Future<StoredTrainingInstance> transitionInstance({
    required StoredTrainingInstance expected,
    required String? ownerUserId,
    required String? expectedActiveInstanceId,
    required InstanceLifecycleAction action,
    TrainingMaxProfile trainingMaxProfile = TrainingMaxProfile.empty,
    PlanStartLoadReview? planStartLoadReview,
    bool discardDraft = false,
  }) => trainingTransaction(() async {
    final current = await fetchInstance(expected.instanceId);
    final activeId = await fetchActiveInstanceIdForUser(ownerUserId);
    if (current == null ||
        current.deletedAt != null ||
        current.ownerUserId != ownerUserId ||
        expected.ownerUserId != ownerUserId ||
        current.version != expected.version ||
        activeId != expectedActiveInstanceId) {
      throw StateError('Training schedule changed. Reload and try again.');
    }
    if (action == InstanceLifecycleAction.stop &&
        activeId != current.instanceId) {
      throw StateError('Only the current plan can be stopped.');
    }
    if (action == InstanceLifecycleAction.restart) {
      final template = await fetchStoredTemplate(
        current.templateId,
        ownerUserId: ownerUserId,
      );
      if (template == null) {
        throw StateError('Training plan is no longer available.');
      }
      final draft = await fetchActiveSessionDraft(
        current.instanceId,
        ownerUserId: ownerUserId,
      );
      if (draft != null && !discardDraft) {
        throw StateError(
          'Finish or discard the active workout before restarting the plan.',
        );
      }
      final fresh = await _createInstanceForTemplate(
        templateId: current.templateId,
        preferredInstanceId: const Uuid().v4(),
        ownerUserId: ownerUserId,
        trainingMaxProfile: trainingMaxProfile,
        planStartLoadReview: planStartLoadReview,
      );
      await saveInstance(
        current.copyWith(
          engineState: {
            ...current.engineState,
            'lifecycle': 'stopped',
            'restartedAs': fresh.instanceId,
          },
        ),
      );
      if (draft != null) {
        await clearActiveSessionDraft(
          current.instanceId,
          ownerUserId: ownerUserId,
        );
      }
      await saveActiveInstanceIdForUser(fresh.instanceId, ownerUserId);
      return (await fetchInstance(fresh.instanceId))!;
    }
    await saveInstance(
      current.copyWith(
        engineState: {
          ...current.engineState,
          'lifecycle': action == InstanceLifecycleAction.stop
              ? 'stopped'
              : 'running',
        },
      ),
    );
    if (action == InstanceLifecycleAction.stop) {
      await clearActiveInstanceIdForUser(ownerUserId);
    } else {
      await saveActiveInstanceIdForUser(current.instanceId, ownerUserId);
    }
    return (await fetchInstance(current.instanceId))!;
  });

  Future<void> _saveInstance(
    StoredTrainingInstance data, {
    required bool preserveRemoteVersion,
    String? syncStatus,
    String? deviceId,
  }) async {
    final encodedStates = data.states
        .map((state) => jsonEncode(state.toJson()))
        .toList();
    final existing = await _database.instanceCollections.getByInstanceId(
      data.instanceId,
    );

    final instance = InstanceCollection()
      ..instanceId = data.instanceId
      ..templateId = data.templateId
      ..currentStatesJson = encodedStates
      ..trainingMaxProfileJson = jsonEncode(data.trainingMaxProfile.toJson())
      ..engineStateJson = jsonEncode(data.engineState)
      ..currentWorkoutIndex = data.currentWorkoutIndex
      ..ownerUserId = data.ownerUserId ?? existing?.ownerUserId
      ..createdAt = preserveRemoteVersion
          ? data.createdAt
          : existing?.createdAt ?? DateTime.now()
      ..lastModifiedAt = preserveRemoteVersion ? data.updatedAt : DateTime.now()
      ..deletedAt = data.deletedAt
      ..lastSyncedAt = data.lastSyncedAt
      ..version = preserveRemoteVersion
          ? data.version
          : (existing?.version ?? data.version) + (existing == null ? 0 : 1)
      ..syncStatusKey =
          syncStatus ??
          (data.syncStatus.isEmpty
              ? _defaultSyncStatus(data.ownerUserId ?? existing?.ownerUserId)
              : data.syncStatus)
      ..lastModifiedByDeviceId =
          deviceId ??
          data.lastModifiedByDeviceId ??
          existing?.lastModifiedByDeviceId;

    await _write(() async {
      await _database.instanceCollections.putByInstanceId(instance);
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.instance,
      entityId: data.instanceId,
      ownerUserId: instance.ownerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: instance.syncStatusKey,
    );
  }

  Future<StoredTrainingInstance?> fetchInstance(String instanceId) async {
    final instance = await _database.instanceCollections.getByInstanceId(
      instanceId,
    );
    if (instance == null) return null;

    return StoredTrainingInstance(
      instanceId: instance.instanceId,
      templateId: instance.templateId,
      currentWorkoutIndex: instance.currentWorkoutIndex,
      ownerUserId: instance.ownerUserId,
      trainingMaxProfile: instance.trainingMaxProfileJson == null
          ? TrainingMaxProfile.empty
          : TrainingMaxProfile.fromJson(
              jsonDecode(instance.trainingMaxProfileJson!)
                  as Map<String, dynamic>,
            ),
      engineState: instance.engineStateJson == null
          ? const {}
          : jsonDecode(instance.engineStateJson!) as Map<String, dynamic>,
      states: instance.currentStatesJson
          .map((encoded) => TrainingState.fromJson(jsonDecode(encoded)))
          .toList(),
      createdAt: instance.createdAt,
      updatedAt: instance.lastModifiedAt,
      deletedAt: instance.deletedAt,
      version: instance.version,
      syncStatus: instance.syncStatusKey,
      lastSyncedAt: instance.lastSyncedAt,
      lastModifiedByDeviceId: instance.lastModifiedByDeviceId,
    );
  }

  Future<void> deleteInstance(String instanceId, {String? ownerUserId}) async {
    final existing = await _database.instanceCollections.getByInstanceId(
      instanceId,
    );
    if (existing == null ||
        existing.deletedAt != null ||
        !_ownerMatches(existing.ownerUserId, ownerUserId)) {
      throw StateError('Training instance cannot be deleted.');
    }
    existing
      ..deletedAt = DateTime.now()
      ..lastModifiedAt = DateTime.now()
      ..version = existing.version + 1
      ..syncStatusKey = SyncStatusKeys.pendingDelete;
    await _write(() async {
      await _database.instanceCollections.putByInstanceId(existing);
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.instance,
      entityId: instanceId,
      ownerUserId: existing.ownerUserId,
      operationType: SyncOperationTypes.delete,
      syncStatus: existing.syncStatusKey,
    );
  }

  // ---------- Workflow Logs ---------- //

  /// Includes tombstones so undoing a log deletion cannot restore an orphan.
  Future<bool> hasWorkoutHistoryForInstance(
    String instanceId, {
    String? ownerUserId,
  }) async {
    if (_isar == null) {
      return (await fetchWorkoutLogs(
        instanceId,
        ownerUserId: ownerUserId,
      )).isNotEmpty;
    }
    return await _database.workoutLogCollections
            .filter()
            .instanceIdEqualTo(instanceId)
            .ownerUserIdEqualTo(ownerUserId)
            .findFirst() !=
        null;
  }

  /// Commits a completed workout as one local business transaction.
  ///
  /// Returns `false` when the same deterministic log ID was already committed.
  /// The log, progressed instance, and their sync queue entries either all
  /// persist or all roll back.
  Future<bool> commitWorkoutConclusion({
    required WorkoutLog logRecord,
    required StoredTrainingInstance expectedInstance,
    required StoredTrainingInstance postInstance,
    required String? ownerUserId,
    String? syncStatus,
  }) async {
    validateWorkoutConclusionCommit(
      logRecord: logRecord,
      expectedInstance: expectedInstance,
      postInstance: postInstance,
      ownerUserId: ownerUserId,
    );

    Future<bool> operation() async {
      final current = await fetchInstance(expectedInstance.instanceId);
      if (current == null ||
          current.deletedAt != null ||
          current.ownerUserId != ownerUserId) {
        throw StateError(
          'The active training instance is no longer available.',
        );
      }

      final existingCollection = await _database.workoutLogCollections
          .getByLogId(logRecord.logId);
      if (existingCollection != null) {
        if (existingCollection.deletedAt != null ||
            existingCollection.ownerUserId != ownerUserId) {
          throw StateError('The workout conclusion ID is no longer available.');
        }
        final existingLog = _logFromCollection(existingCollection);
        validateMatchingWorkoutConclusion(existingLog, logRecord);
        final existingPost = existingLog.postConclusionSnapshot!;
        if (instanceMatchesWorkoutProgressionSnapshot(current, existingPost)) {
          return false;
        }
      }

      final expectedSnapshot = logRecord.preConclusionSnapshot!;
      if (current.version != expectedInstance.version ||
          !instanceMatchesWorkoutProgressionSnapshot(
            current,
            expectedSnapshot,
          )) {
        throw StateError(
          'The training instance changed before the workout could be saved.',
        );
      }

      final resolvedSyncStatus = syncStatus ?? _defaultSyncStatus(ownerUserId);
      if (existingCollection == null) {
        await logWorkout(
          logRecord,
          ownerUserId: ownerUserId,
          syncStatus: resolvedSyncStatus,
        );
      }
      await saveInstance(
        postInstance.copyWith(version: expectedInstance.version + 1),
        syncStatus: resolvedSyncStatus,
      );
      return true;
    }

    if (Zone.current[agentTransactionZoneKey] == true) {
      return operation();
    }
    return _database.writeTxn(
      () => runZoned(operation, zoneValues: {agentTransactionZoneKey: true}),
    );
  }

  Future<void> logWorkout(
    WorkoutLog logRecord, {
    String? ownerUserId,
    String? syncStatus,
    String? deviceId,
  }) async {
    final resolvedLog = _withResolvedLogId(logRecord);
    final encodedLog = jsonEncode(resolvedLog.toJson());
    final logId = resolvedLog.logId;
    final existing = await _database.workoutLogCollections.getByLogId(logId);

    final collection = WorkoutLogCollection()
      ..logId = logId
      ..instanceId = resolvedLog.instanceId
      ..workoutId = resolvedLog.workoutId
      ..workoutName = resolvedLog.workoutName
      ..ownerUserId = ownerUserId ?? existing?.ownerUserId
      ..rawJsonPayload = encodedLog
      ..completedAt = resolvedLog.completedAt
      ..deletedAt = null
      ..lastSyncedAt = existing?.lastSyncedAt
      ..version = (existing?.version ?? 0) + 1
      ..syncStatusKey =
          syncStatus ?? _defaultSyncStatus(ownerUserId ?? existing?.ownerUserId)
      ..lastModifiedByDeviceId = deviceId ?? existing?.lastModifiedByDeviceId;

    await _write(() async {
      await _database.workoutLogCollections.putByLogId(collection);
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.workoutLog,
      entityId: logId,
      ownerUserId: collection.ownerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: collection.syncStatusKey,
    );
  }

  Future<bool> workoutLogIdReserved(String id) async =>
      await _database.workoutLogCollections.getByLogId(id) != null;

  Future<WorkoutLog?> fetchWorkoutLogById(
    String logId, {
    String? ownerUserId,
  }) async {
    final collection = await _database.workoutLogCollections.getByLogId(logId);
    if (collection == null ||
        collection.deletedAt != null ||
        !_ownerMatches(collection.ownerUserId, ownerUserId)) {
      return null;
    }
    return _logFromCollection(collection);
  }

  Future<void> updateWorkoutLog(
    WorkoutLog logRecord, {
    String? ownerUserId,
    String? syncStatus,
    String? deviceId,
  }) async {
    final existing = await _database.workoutLogCollections.getByLogId(
      logRecord.logId,
    );
    if (existing == null) {
      throw StateError('Workout log not found: ${logRecord.logId}');
    }

    final encodedLog = jsonEncode(logRecord.toJson());
    final collection = WorkoutLogCollection()
      ..id = existing.id
      ..logId = logRecord.logId
      ..instanceId = logRecord.instanceId
      ..workoutId = logRecord.workoutId
      ..workoutName = logRecord.workoutName
      ..ownerUserId = ownerUserId ?? existing.ownerUserId
      ..rawJsonPayload = encodedLog
      ..completedAt = logRecord.completedAt
      ..deletedAt = existing.deletedAt
      ..lastSyncedAt = existing.lastSyncedAt
      ..version = existing.version + 1
      ..syncStatusKey =
          syncStatus ?? _defaultSyncStatus(ownerUserId ?? existing.ownerUserId)
      ..lastModifiedByDeviceId = deviceId ?? existing.lastModifiedByDeviceId;

    await _write(() async {
      await _database.workoutLogCollections.putByLogId(collection);
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.workoutLog,
      entityId: collection.logId,
      ownerUserId: collection.ownerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: collection.syncStatusKey,
    );
  }

  Future<void> deleteWorkoutLog(String logId, {String? ownerUserId}) async {
    final existing = await _database.workoutLogCollections.getByLogId(logId);
    if (existing == null ||
        existing.deletedAt != null ||
        !_ownerMatches(existing.ownerUserId, ownerUserId)) {
      return;
    }

    existing
      ..deletedAt = DateTime.now()
      ..version = existing.version + 1
      ..syncStatusKey = SyncStatusKeys.pendingDelete;
    await _write(() async {
      await _database.workoutLogCollections.putByLogId(existing);
    });
    await _enqueueSync(
      entityType: SyncEntityTypes.workoutLog,
      entityId: logId,
      ownerUserId: existing.ownerUserId,
      operationType: SyncOperationTypes.delete,
      syncStatus: existing.syncStatusKey,
    );
  }

  Future<List<WorkoutLog>> fetchWorkoutLogs(
    String instanceId, {
    String? ownerUserId,
  }) async {
    final collections = await _database.workoutLogCollections.where().findAll();
    final logs = collections
        .where(
          (collection) =>
              collection.instanceId == instanceId &&
              collection.deletedAt == null &&
              _ownerMatches(collection.ownerUserId, ownerUserId),
        )
        .map(_logFromCollection)
        .toList();
    logs.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return logs;
  }

  Future<List<WorkoutLog>> fetchAllWorkoutLogs({String? ownerUserId}) async {
    final collections = await _database.workoutLogCollections.where().findAll();
    final logs = collections
        .where(
          (collection) =>
              collection.deletedAt == null &&
              _ownerMatches(collection.ownerUserId, ownerUserId),
        )
        .map(_logFromCollection)
        .toList();
    logs.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return logs;
  }

  Future<int> _instanceCountForTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final instances = await _database.instanceCollections
        .filter()
        .templateIdEqualTo(templateId)
        .findAll();
    return instances
        .where(
          (instance) =>
              instance.deletedAt == null &&
              _ownerMatches(instance.ownerUserId, ownerUserId),
        )
        .length;
  }

  StoredTemplateRecord _toStoredTemplateRecord(
    TemplateCollection collection,
    int instanceCount,
  ) {
    return StoredTemplateRecord(
      template: PlanTemplate.fromJson(jsonDecode(collection.rawJsonPayload)),
      isBuiltIn: collection.isBuiltIn,
      sourceTemplateId: collection.sourceTemplateId,
      createdAt: collection.createdAt,
      lastModifiedAt: collection.lastModifiedAt,
      instanceCount: instanceCount,
      ownerUserId: collection.ownerUserId,
      deletedAt: collection.deletedAt,
      version: collection.version,
      syncStatus: collection.syncStatusKey,
      lastSyncedAt: collection.lastSyncedAt,
      lastModifiedByDeviceId: collection.lastModifiedByDeviceId,
    );
  }

  Future<String> fetchOrCreateDeviceId() async {
    final existing = await _fetchStringState(_deviceIdStateKey);
    if (existing case final value?) {
      return value;
    }
    final deviceId = const Uuid().v4();
    await _saveStringState(_deviceIdStateKey, deviceId);
    return deviceId;
  }

  Future<void> claimLocalDataForUser(String ownerUserId) async {
    final now = DateTime.now();
    final localActiveInstanceId = await fetchActiveInstanceIdForUser(null);
    final userActiveInstanceId = await fetchActiveInstanceIdForUser(
      ownerUserId,
    );
    final remappedInstanceIds = <String, String>{};
    final staleQueueKeys = <String>[];
    final queuedUpserts =
        <(String entityType, String entityId, String? ownerUserId)>[];
    await _write(() async {
      final templates = await _database.templateCollections.where().findAll();
      for (final template in templates) {
        if (!template.isBuiltIn && template.ownerUserId == null) {
          template.ownerUserId = ownerUserId;
          template.syncStatusKey = SyncStatusKeys.pendingUpload;
          template.lastModifiedAt = now;
          await _database.templateCollections.put(template);
          queuedUpserts.add((
            SyncEntityTypes.template,
            template.templateId,
            ownerUserId,
          ));
        }
      }

      final instances = await _database.instanceCollections.where().findAll();
      for (final instance in instances) {
        if (instance.ownerUserId == null) {
          final oldInstanceId = instance.instanceId;
          final scopedInstanceId = _scopedInstanceIdForUser(
            oldInstanceId,
            ownerUserId,
          );
          if (scopedInstanceId != oldInstanceId) {
            instance.instanceId = scopedInstanceId;
            remappedInstanceIds[oldInstanceId] = scopedInstanceId;
            staleQueueKeys.add('${SyncEntityTypes.instance}:$oldInstanceId');
          }
          instance.ownerUserId = ownerUserId;
          instance.syncStatusKey = SyncStatusKeys.pendingUpload;
          instance.lastModifiedAt = now;
          await _database.instanceCollections.put(instance);
          queuedUpserts.add((
            SyncEntityTypes.instance,
            instance.instanceId,
            ownerUserId,
          ));
        }
      }

      final logs = await _database.workoutLogCollections.where().findAll();
      for (final log in logs) {
        if (log.ownerUserId == null) {
          final remappedInstanceId = remappedInstanceIds[log.instanceId];
          if (remappedInstanceId != null) {
            log.instanceId = remappedInstanceId;
            log.rawJsonPayload = _remapWorkoutLogInstanceId(
              log.rawJsonPayload,
              remappedInstanceId,
            );
          }
          log.ownerUserId = ownerUserId;
          log.syncStatusKey = SyncStatusKeys.pendingUpload;
          await _database.workoutLogCollections.put(log);
          queuedUpserts.add((
            SyncEntityTypes.workoutLog,
            log.logId,
            ownerUserId,
          ));
        }
      }

      final userContents = await _database.userContentCollections
          .where()
          .findAll();
      for (final content in userContents) {
        if (content.ownerUserId != null) continue;
        content
          ..ownerUserId = ownerUserId
          ..syncStatusKey = content.deletedAt == null
              ? SyncStatusKeys.pendingUpload
              : SyncStatusKeys.pendingDelete
          ..lastModifiedAt = now;
        await _database.userContentCollections.putByContentKey(content);
        queuedUpserts.add((
          SyncEntityTypes.userContent,
          content.contentId,
          ownerUserId,
        ));
      }

      final remappedActiveInstanceId =
          remappedInstanceIds[localActiveInstanceId];
      if (userActiveInstanceId == null && remappedActiveInstanceId != null) {
        final state = AppStateCollection()
          ..stateKey = _scopedStateKey(_activeStateKey, ownerUserId)
          ..activeInstanceId = remappedActiveInstanceId
          ..updatedAt = now;
        await _database.appStateCollections.putByStateKey(state);
      }

      for (final queueKey in staleQueueKeys) {
        await _database.syncQueueCollections.deleteByQueueKey(queueKey);
      }
    });

    for (final item in queuedUpserts) {
      await _enqueueSync(
        entityType: item.$1,
        entityId: item.$2,
        ownerUserId: item.$3,
        operationType: SyncOperationTypes.upsert,
        syncStatus: SyncStatusKeys.pendingUpload,
      );
    }
  }

  bool _templateVisibleToUser(
    TemplateCollection collection,
    String? ownerUserId,
  ) {
    if (collection.deletedAt != null) {
      return false;
    }
    if (collection.isBuiltIn) {
      return true;
    }
    return _ownerMatches(collection.ownerUserId, ownerUserId);
  }

  bool _ownerMatches(String? recordOwnerUserId, String? ownerUserId) {
    return recordOwnerUserId == ownerUserId;
  }

  String _defaultSyncStatus(String? ownerUserId) {
    return ownerUserId == null
        ? SyncStatusKeys.localOnly
        : SyncStatusKeys.pendingUpload;
  }

  String _scopedStateKey(String baseKey, String? ownerUserId) {
    if (ownerUserId == null || ownerUserId.isEmpty) {
      return baseKey;
    }
    return '$baseKey:$ownerUserId';
  }

  Future<String?> _fetchStringState(String stateKey) async {
    final state = await _database.appStateCollections.getByStateKey(stateKey);
    return state?.stringValue;
  }

  Future<void> _saveStringState(String stateKey, String value) async {
    final existing = await _database.appStateCollections.getByStateKey(
      stateKey,
    );
    final state = existing ?? AppStateCollection();
    state.stateKey = stateKey;
    state.stringValue = value;
    state.updatedAt = DateTime.now();
    await _write(() async {
      await _database.appStateCollections.putByStateKey(state);
    });
  }

  Future<void> _clearStateByKey(String stateKey) async {
    final existing = await _database.appStateCollections.getByStateKey(
      stateKey,
    );
    if (existing == null) {
      return;
    }
    await _write(() async {
      await _database.appStateCollections.delete(existing.id);
    });
  }

  Future<void> _enqueueSync({
    required String entityType,
    required String entityId,
    required String operationType,
    required String? ownerUserId,
    required String syncStatus,
  }) async {
    if (syncStatus == SyncStatusKeys.synced) {
      return;
    }
    await _write(
      () => _putSyncQueueItem(
        entityType: entityType,
        entityId: entityId,
        operationType: operationType,
        ownerUserId: ownerUserId,
      ),
    );
  }

  Future<void> _putSyncQueueItem({
    required String entityType,
    required String entityId,
    required String operationType,
    required String? ownerUserId,
  }) async {
    final queueKey = '$entityType:$entityId';
    final existing = await _database.syncQueueCollections.getByQueueKey(
      queueKey,
    );
    final queueItem = SyncQueueCollection()
      ..queueKey = queueKey
      ..ownerUserId = ownerUserId
      ..entityType = entityType
      ..entityId = entityId
      ..operationType = operationType
      ..createdAt = existing?.createdAt ?? DateTime.now()
      ..updatedAt = DateTime.now();
    await _database.syncQueueCollections.putByQueueKey(queueItem);
  }

  WorkoutLog _withResolvedLogId(WorkoutLog logRecord) {
    if (logRecord.logId.isNotEmpty) {
      return logRecord;
    }
    return logRecord.copyWith(
      logId:
          '${logRecord.instanceId}_${logRecord.workoutId}_${logRecord.completedAt.millisecondsSinceEpoch}',
    );
  }

  WorkoutLog _logFromCollection(WorkoutLogCollection collection) {
    final log = WorkoutLog.fromJson(
      jsonDecode(collection.rawJsonPayload) as Map<String, dynamic>,
    );
    return log.logId.isEmpty ? log.copyWith(logId: collection.logId) : log;
  }

  String _remapWorkoutLogInstanceId(String rawJsonPayload, String instanceId) {
    final payload = jsonDecode(rawJsonPayload) as Map<String, dynamic>;
    payload['instanceId'] = instanceId;
    return jsonEncode(payload);
  }

  String _scopedInstanceIdForUser(String instanceId, String ownerUserId) {
    if (instanceId.startsWith('$ownerUserId-')) {
      return instanceId;
    }
    return '$ownerUserId-$instanceId';
  }

  String _slugifyTemplateId(String value) {
    final slug = value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'shared-template' : slug;
  }

  String _generatedTemplateId(String name, {String? fallbackSourceId}) {
    final seed = _slugifyTemplateId(name);
    final base = seed == 'shared-template'
        ? _slugifyTemplateId(fallbackSourceId ?? name)
        : seed;
    return '$base-${const Uuid().v4()}';
  }

  Future<void> _syncBuiltInTemplate({
    required String templateId,
    required Future<PlanTemplate> Function() loadTemplate,
  }) async {
    await saveTemplate(await loadTemplate(), isBuiltIn: true);
  }

  Future<bool> _hasStoredBuiltInTemplate(String templateId) async {
    final template = await _database.templateCollections.getByTemplateId(
      templateId,
    );
    return template != null && template.isBuiltIn && template.deletedAt == null;
  }

  Future<void> _purgeLegacyBuiltInInstanceIfNeeded(String instanceId) async {
    final instance = await fetchInstance(instanceId);
    if (instance == null || instance.trainingMaxProfile.isNotEmpty) {
      return;
    }

    await _write(() async {
      await _database.instanceCollections.deleteByInstanceId(instanceId);
    });

    final activeInstanceId = await fetchActiveInstanceId();
    if (activeInstanceId == instanceId) {
      await clearActiveInstanceId();
    }
  }

  Future<StoredTrainingInstance> _createInstanceForTemplate({
    required String templateId,
    required String preferredInstanceId,
    required TrainingMaxProfile trainingMaxProfile,
    required PlanStartLoadReview? planStartLoadReview,
    String? ownerUserId,
  }) async {
    final template = await fetchTemplate(templateId);
    if (template == null) {
      throw StateError('Template not found for instance creation: $templateId');
    }
    if (template.requiredTrainingMaxKeys.isNotEmpty &&
        trainingMaxProfile.isEmpty) {
      throw StateError(
        'Training max setup required before activating ${template.name}.',
      );
    }

    final instance = StoredTrainingInstance(
      instanceId: preferredInstanceId,
      templateId: templateId,
      currentWorkoutIndex: 0,
      ownerUserId: ownerUserId,
      trainingMaxProfile: trainingMaxProfile,
      engineState: engineStateWithPlanStartLoadReview(
        buildInitialEngineState(template),
        planStartLoadReview,
      ),
      states: buildStarterStatesForTemplate(
        template,
        trainingMaxProfile: trainingMaxProfile,
        startingLoadOverridesKg:
            planStartLoadReview?.confirmedOverridesKg ?? const {},
      ),
    );
    await saveInstance(instance);
    return instance;
  }

  String _defaultInstanceIdForTemplate(
    String templateId, {
    String? ownerUserId,
  }) {
    final baseId = _baseDefaultInstanceIdForTemplate(templateId);
    if (ownerUserId == null || ownerUserId.isEmpty) {
      return baseId;
    }
    return '$ownerUserId-$baseId';
  }

  String _baseDefaultInstanceIdForTemplate(String templateId) {
    if (templateId == GzclpSeed.templateId) {
      return GzclpSeed.instanceId;
    }
    if (templateId == JackedAndTanSeed.templateId) {
      return JackedAndTanSeed.instanceId;
    }
    if (templateId == TsaIntermediateSeed.templateId) {
      return TsaIntermediateSeed.instanceId;
    }
    if (templateId == Powerbuilding4Day12WeekSeed.templateId) {
      return Powerbuilding4Day12WeekSeed.instanceId;
    }
    return 'instance-$templateId';
  }
}

class PlanEditConflict implements Exception {
  const PlanEditConflict(this.latest, {this.cloudRow, this.localAtReview});
  final StoredTemplateRecord? latest;
  final Map<String, dynamic>? cloudRow;
  final StoredTemplateRecord? localAtReview;
}

class StoredTemplateRecord {
  StoredTemplateRecord({
    required this.template,
    required this.isBuiltIn,
    required this.sourceTemplateId,
    required this.createdAt,
    required this.lastModifiedAt,
    required this.instanceCount,
    this.ownerUserId,
    this.deletedAt,
    this.version = 1,
    this.syncStatus = SyncStatusKeys.localOnly,
    this.lastSyncedAt,
    this.lastModifiedByDeviceId,
  });

  final PlanTemplate template;
  final bool isBuiltIn;
  final String? sourceTemplateId;
  final DateTime createdAt;
  final DateTime lastModifiedAt;
  final int instanceCount;
  final String? ownerUserId;
  final DateTime? deletedAt;
  final int version;
  final String syncStatus;
  final DateTime? lastSyncedAt;
  final String? lastModifiedByDeviceId;

  bool get isUserOwned => !isBuiltIn;
}

enum InstanceLifecycleAction { stop, resume, restart }

class StoredTrainingInstance {
  StoredTrainingInstance({
    required this.instanceId,
    required this.templateId,
    required this.currentWorkoutIndex,
    this.ownerUserId,
    this.trainingMaxProfile = TrainingMaxProfile.empty,
    this.engineState = const {},
    required this.states,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deletedAt,
    this.version = 1,
    this.syncStatus = SyncStatusKeys.localOnly,
    this.lastSyncedAt,
    this.lastModifiedByDeviceId,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  final String instanceId;
  final String templateId;
  final int currentWorkoutIndex;
  final String? ownerUserId;
  final TrainingMaxProfile trainingMaxProfile;
  final Map<String, dynamic> engineState;
  final List<TrainingState> states;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int version;
  final String syncStatus;
  final DateTime? lastSyncedAt;
  final String? lastModifiedByDeviceId;

  PlanStartLoadReview? get planStartLoadReview =>
      planStartLoadReviewFromEngineState(engineState);

  StoredTrainingInstance copyWith({
    String? instanceId,
    String? templateId,
    int? currentWorkoutIndex,
    String? ownerUserId,
    TrainingMaxProfile? trainingMaxProfile,
    Map<String, dynamic>? engineState,
    List<TrainingState>? states,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    int? version,
    String? syncStatus,
    DateTime? lastSyncedAt,
    String? lastModifiedByDeviceId,
  }) {
    return StoredTrainingInstance(
      instanceId: instanceId ?? this.instanceId,
      templateId: templateId ?? this.templateId,
      currentWorkoutIndex: currentWorkoutIndex ?? this.currentWorkoutIndex,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      trainingMaxProfile: trainingMaxProfile ?? this.trainingMaxProfile,
      engineState: engineState ?? this.engineState,
      states: states ?? this.states,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastModifiedByDeviceId:
          lastModifiedByDeviceId ?? this.lastModifiedByDeviceId,
    );
  }
}

void validateWorkoutConclusionCommit({
  required WorkoutLog logRecord,
  required StoredTrainingInstance expectedInstance,
  required StoredTrainingInstance postInstance,
  required String? ownerUserId,
}) {
  if (logRecord.logId.isEmpty ||
      logRecord.instanceId != expectedInstance.instanceId ||
      postInstance.instanceId != expectedInstance.instanceId ||
      expectedInstance.ownerUserId != ownerUserId ||
      postInstance.ownerUserId != ownerUserId ||
      logRecord.preConclusionSnapshot == null ||
      logRecord.postConclusionSnapshot == null ||
      !instanceMatchesWorkoutProgressionSnapshot(
        expectedInstance,
        logRecord.preConclusionSnapshot!,
      ) ||
      !instanceMatchesWorkoutProgressionSnapshot(
        postInstance,
        logRecord.postConclusionSnapshot!,
      )) {
    throw StateError('Invalid workout conclusion transaction.');
  }
}

void validateMatchingWorkoutConclusion(
  WorkoutLog existing,
  WorkoutLog requested,
) {
  if (existing.instanceId != requested.instanceId ||
      existing.workoutId != requested.workoutId ||
      existing.postConclusionSnapshot == null ||
      requested.postConclusionSnapshot == null ||
      !workoutProgressionSnapshotsMatch(
        existing.postConclusionSnapshot!,
        requested.postConclusionSnapshot!,
      )) {
    throw StateError('The workout conclusion ID is already in use.');
  }
}

bool instanceMatchesWorkoutProgressionSnapshot(
  StoredTrainingInstance instance,
  WorkoutProgressionSnapshot snapshot,
) {
  return workoutProgressionSnapshotsMatch(
    WorkoutProgressionSnapshot(
      templateId: instance.templateId,
      currentWorkoutIndex: instance.currentWorkoutIndex,
      trainingMaxProfile: instance.trainingMaxProfile,
      engineState: instance.engineState,
      states: instance.states,
    ),
    snapshot,
  );
}

bool workoutProgressionSnapshotsMatch(
  WorkoutProgressionSnapshot left,
  WorkoutProgressionSnapshot right,
) {
  const equality = DeepCollectionEquality();
  return left.templateId == right.templateId &&
      left.currentWorkoutIndex == right.currentWorkoutIndex &&
      equality.equals(
        left.trainingMaxProfile.values,
        right.trainingMaxProfile.values,
      ) &&
      equality.equals(left.engineState, right.engineState) &&
      equality.equals(left.states, right.states);
}

class TrainingMaxSetupRequirement {
  const TrainingMaxSetupRequirement({
    required this.templateId,
    required this.templateName,
    required this.liftKeys,
  });

  final String templateId;
  final String templateName;
  final List<String> liftKeys;
}
