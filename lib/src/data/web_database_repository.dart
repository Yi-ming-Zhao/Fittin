import 'dart:convert';

import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/seeds/built_in_seed_coordinator.dart';
import 'package:fittin_v2/src/data/seeds/gzclp_seed.dart';
import 'package:fittin_v2/src/data/seeds/jacked_and_tan_seed.dart';
import 'package:fittin_v2/src/data/seeds/powerbuilding_4day_12week_seed.dart';
import 'package:fittin_v2/src/data/seeds/seed_utils.dart';
import 'package:fittin_v2/src/data/seeds/tsa_intermediate_seed.dart';
import 'package:fittin_v2/src/data/sync/sync_models.dart';
import 'package:fittin_v2/src/data/web_local_store.dart';
import 'package:fittin_v2/src/data/web_storage_models.dart';
import 'package:fittin_v2/src/domain/models/training_max.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/models/user_content.dart';
import 'package:fittin_v2/src/domain/user_content_validation.dart';
import 'package:fittin_v2/src/domain/plan_start_load_review.dart';
import 'package:fittin_v2/src/domain/one_rep_max.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';
import 'package:uuid/uuid.dart';

class WebDatabaseRepository extends DatabaseRepository {
  WebDatabaseRepository(this.store);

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

  final WebLocalStore store;

  @override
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
    final activeInstanceId = await fetchActiveInstanceId();
    final activeInstance = activeInstanceId == null
        ? null
        : await fetchInstance(activeInstanceId);
    if (activeInstanceId != null && activeInstance == null) {
      await clearActiveInstanceId();
    }
  }

  Future<void> _syncBuiltInTemplate({
    required String templateId,
    required Future<PlanTemplate> Function() loadTemplate,
  }) async {
    final template = await loadTemplate();
    final existing = await store.getRecord(WebStoreNames.templates, templateId);
    if (existing != null &&
        existing['isBuiltIn'] == true &&
        existing['rawJsonPayload'] == jsonEncode(template.toJson())) {
      return;
    }
    await saveTemplate(template, isBuiltIn: true);
  }

  Future<bool> _hasStoredBuiltInTemplate(String templateId) async {
    final template = await store.getRecord(WebStoreNames.templates, templateId);
    return template != null &&
        template['isBuiltIn'] == true &&
        parseStoredDateTime(template['deletedAt']) == null;
  }

  @override
  Future<void> saveTemplate(
    PlanTemplate template, {
    bool isBuiltIn = false,
    String? sourceTemplateId,
    String? ownerUserId,
    String? syncStatus,
    String? deviceId,
  }) async {
    final existing = await store.getRecord(
      WebStoreNames.templates,
      template.id,
    );
    final now = DateTime.now();
    final resolvedOwnerUserId =
        existing?['ownerUserId'] as String? ?? ownerUserId;
    final doc = <String, dynamic>{
      'templateId': template.id,
      'editingBaseVersion': existing?['syncStatusKey'] == SyncStatusKeys.synced
          ? existing!['version']
          : existing?['editingBaseVersion'] ?? 0,
      'name': template.name,
      'description': template.description,
      'isBuiltIn': existing?['isBuiltIn'] as bool? ?? isBuiltIn,
      'sourceTemplateId':
          existing?['sourceTemplateId'] as String? ?? sourceTemplateId,
      'ownerUserId': resolvedOwnerUserId,
      'createdAt':
          existing?['createdAt'] as String? ?? serializeStoredDateTime(now),
      'lastModifiedAt': serializeStoredDateTime(now),
      'deletedAt': null,
      'lastSyncedAt': existing?['lastSyncedAt'],
      'version': (existing?['version'] as int? ?? 0) + 1,
      'syncStatusKey': syncStatus ?? _defaultSyncStatus(resolvedOwnerUserId),
      'lastModifiedByDeviceId': deviceId ?? existing?['lastModifiedByDeviceId'],
      'rawJsonPayload': jsonEncode(template.toJson()),
    };
    await store.putRecord(WebStoreNames.templates, template.id, doc);
    await _enqueueSync(
      entityType: SyncEntityTypes.template,
      entityId: template.id,
      ownerUserId: resolvedOwnerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: doc['syncStatusKey'] as String,
    );
  }

  @override
  Future<PlanTemplate?> fetchTemplate(String templateId) async {
    final doc = await store.getRecord(WebStoreNames.templates, templateId);
    if (doc == null || parseStoredDateTime(doc['deletedAt']) != null) {
      return null;
    }
    return PlanTemplate.fromJson(
      jsonDecode(doc['rawJsonPayload'] as String) as Map<String, dynamic>,
    );
  }

  @override
  Future<void> installReviewedPlan(
    StoredTemplateRecord local,
    Map<String, dynamic> row,
  ) async {
    final id = local.template.id;
    final c = await store.getRecord(WebStoreNames.templates, id);
    if (c == null ||
        c['isBuiltIn'] == true ||
        c['ownerUserId'] == null ||
        row['id'] != id ||
        c['ownerUserId'] != row['user_id'] ||
        local.ownerUserId != c['ownerUserId'] ||
        local.version != c['version'] ||
        c['syncStatusKey'] != SyncStatusKeys.conflict) {
      throw StateError('Plan changed');
    }
    c.addAll({
      'rawJsonPayload': row['raw_json'],
      'name': row['name'],
      'description': row['description'] ?? '',
      'sourceTemplateId': row['source_plan_id'],
      'lastModifiedAt': row['updated_at'],
      'version': row['version'],
      'deletedAt': row['deleted_at'],
      'syncStatusKey': SyncStatusKeys.synced,
      'lastSyncedAt': serializeStoredDateTime(DateTime.now()),
      'lastModifiedByDeviceId': row['last_modified_by_device_id'],
    });
    await store.putRecord(WebStoreNames.templates, id, c);
    await store.deleteRecord(
      WebStoreNames.syncQueue,
      '${SyncEntityTypes.template}:$id',
    );
  }

  @override
  Future<StoredTemplateRecord?> fetchStoredTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final doc = await store.getRecord(WebStoreNames.templates, templateId);
    if (doc == null) {
      return null;
    }
    if (!_templateVisibleToUser(doc, ownerUserId)) {
      return null;
    }
    final instanceCount = await _instanceCountForTemplate(
      templateId,
      ownerUserId: ownerUserId,
    );
    return storedTemplateRecordFromDoc(doc, instanceCount: instanceCount);
  }

  @override
  Future<List<StoredTemplateRecord>> fetchTemplates({
    String? ownerUserId,
  }) async {
    final templateDocs = await store.getAllRecords(WebStoreNames.templates);
    final instanceDocs = await store.getAllRecords(WebStoreNames.instances);
    final counts = <String, int>{};
    for (final doc in instanceDocs) {
      if (parseStoredDateTime(doc['deletedAt']) != null) {
        continue;
      }
      if (!_ownerMatches(doc['ownerUserId'] as String?, ownerUserId)) {
        continue;
      }
      counts.update(
        doc['templateId'] as String,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }

    final records = templateDocs
        .where((doc) => _templateVisibleToUser(doc, ownerUserId))
        .map(
          (doc) => storedTemplateRecordFromDoc(
            doc,
            instanceCount: counts[doc['templateId'] as String] ?? 0,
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

  @override
  Future<void> deleteTemplate(String templateId, {String? ownerUserId}) async {
    final existing = await store.getRecord(WebStoreNames.templates, templateId);
    if (existing == null ||
        parseStoredDateTime(existing['deletedAt']) != null ||
        existing['isBuiltIn'] == true ||
        !_ownerMatches(existing['ownerUserId'] as String?, ownerUserId)) {
      throw StateError('Template cannot be deleted.');
    }
    final instances = await store.getAllRecords(WebStoreNames.instances);
    if (instances.any(
      (instance) =>
          instance['templateId'] == templateId &&
          instance['ownerUserId'] == ownerUserId &&
          parseStoredDateTime(instance['deletedAt']) == null,
    )) {
      throw StateError('A plan with training history cannot be deleted.');
    }
    for (final instance in instances.where(
      (row) =>
          row['templateId'] == templateId && row['ownerUserId'] == ownerUserId,
    )) {
      if (await hasWorkoutHistoryForInstance(
        instance['instanceId'] as String,
        ownerUserId: ownerUserId,
      )) {
        throw StateError('A plan with training history cannot be deleted.');
      }
    }
    existing['deletedAt'] = serializeStoredDateTime(DateTime.now());
    existing['lastModifiedAt'] = serializeStoredDateTime(DateTime.now());
    existing['version'] = (existing['version'] as int? ?? 0) + 1;
    existing['syncStatusKey'] = SyncStatusKeys.pendingDelete;
    await store.putRecord(WebStoreNames.templates, templateId, existing);
    await _enqueueSync(
      entityType: SyncEntityTypes.template,
      entityId: templateId,
      ownerUserId: existing['ownerUserId'] as String?,
      operationType: SyncOperationTypes.delete,
      syncStatus: SyncStatusKeys.pendingDelete,
    );
  }

  @override
  Future<String?> fetchActiveInstanceId() async {
    return fetchActiveInstanceIdForUser(null);
  }

  @override
  Future<String?> fetchActiveInstanceIdForUser(String? ownerUserId) async {
    final doc = await store.getRecord(
      WebStoreNames.appState,
      _scopedStateKey(_activeStateKey, ownerUserId),
    );
    return doc?['activeInstanceId'] as String?;
  }

  @override
  Future<void> saveActiveInstanceId(String instanceId) async {
    return saveActiveInstanceIdForUser(instanceId, null);
  }

  @override
  Future<void> saveActiveInstanceIdForUser(
    String instanceId,
    String? ownerUserId,
  ) async {
    final key = _scopedStateKey(_activeStateKey, ownerUserId);
    final doc = <String, dynamic>{
      'stateKey': key,
      'activeInstanceId': instanceId,
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    };
    await store.putRecord(WebStoreNames.appState, key, doc);
  }

  @override
  Future<void> clearActiveInstanceId() async {
    return clearActiveInstanceIdForUser(null);
  }

  @override
  Future<void> clearActiveInstanceIdForUser(String? ownerUserId) async {
    final key = _scopedStateKey(_activeStateKey, ownerUserId);
    final doc = <String, dynamic>{
      'stateKey': key,
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    };
    await store.putRecord(WebStoreNames.appState, key, doc);
  }

  @override
  Future<DateTime?> fetchSyncCursor(String ownerUserId, String table) async {
    final doc = await store.getRecord(
      WebStoreNames.appState,
      '$_syncCursorKey:$ownerUserId:$table',
    );
    return parseStoredDateTime(doc?['cursor']);
  }

  @override
  Future<void> saveSyncCursor(
    String ownerUserId,
    String table,
    DateTime value,
  ) async {
    final key = '$_syncCursorKey:$ownerUserId:$table';
    await store.putRecord(WebStoreNames.appState, key, {
      'stateKey': key,
      'cursor': serializeStoredDateTime(value.toUtc()),
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    });
  }

  @override
  Future<AppLocale> fetchAppLocale() async {
    final doc = await store.getRecord(WebStoreNames.appState, _localeStateKey);
    return AppLocaleX.fromCode(doc?['localeCode'] as String?);
  }

  @override
  Future<void> saveAppLocale(AppLocale locale) async {
    await store.putRecord(WebStoreNames.appState, _localeStateKey, {
      'stateKey': _localeStateKey,
      'localeCode': locale.code,
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    });
  }

  @override
  Future<OneRepMaxFormula> fetchAnalyticsFormula() async {
    final doc = await store.getRecord(
      WebStoreNames.appState,
      _analyticsFormulaStateKey,
    );
    return OneRepMaxFormulaX.fromKey(doc?['analyticsFormulaKey'] as String?);
  }

  @override
  Future<void> saveAnalyticsFormula(OneRepMaxFormula formula) async {
    await store.putRecord(WebStoreNames.appState, _analyticsFormulaStateKey, {
      'stateKey': _analyticsFormulaStateKey,
      'analyticsFormulaKey': formula.key,
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    });
  }

  @override
  Future<double> fetchGlassOpacity() async {
    final doc = await store.getRecord(WebStoreNames.appState, _glassOpacityKey);
    return (doc?['glassOpacity'] as num?)?.toDouble() ?? 0.3;
  }

  @override
  Future<void> saveGlassOpacity(double opacity) async {
    await store.putRecord(WebStoreNames.appState, _glassOpacityKey, {
      'stateKey': _glassOpacityKey,
      'glassOpacity': opacity,
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    });
  }

  @override
  Future<double> fetchKgBarWeight() async {
    final value = await _fetchStringState(_kgBarWeightKey);
    return double.tryParse(value ?? '') ?? defaultKgBarWeight;
  }

  @override
  Future<void> saveKgBarWeight(double value) async {
    await _saveStringState(_kgBarWeightKey, value.toString());
  }

  @override
  Future<double> fetchLbBarWeight() async {
    final value = await _fetchStringState(_lbBarWeightKey);
    return double.tryParse(value ?? '') ?? defaultLbBarWeight;
  }

  @override
  Future<void> saveLbBarWeight(double value) async {
    await _saveStringState(_lbBarWeightKey, value.toString());
  }

  @override
  Future<String?> fetchHomeDisplayName({String? ownerUserId}) async {
    return _fetchStringState(_scopedStateKey(_homeDisplayNameKey, ownerUserId));
  }

  @override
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

  @override
  Future<void> clearHomeDisplayName({String? ownerUserId}) async {
    await store.deleteRecord(
      WebStoreNames.appState,
      _scopedStateKey(_homeDisplayNameKey, ownerUserId),
    );
  }

  @override
  Future<DateTime?> fetchHomeMilestonesLastSeenAt({String? ownerUserId}) async {
    final value = await _fetchStringState(
      _scopedStateKey(_homeMilestonesLastSeenAtKey, ownerUserId),
    );
    return value == null ? null : DateTime.tryParse(value)?.toLocal();
  }

  @override
  Future<void> saveHomeMilestonesLastSeenAt(
    DateTime value, {
    String? ownerUserId,
  }) async {
    await _saveStringState(
      _scopedStateKey(_homeMilestonesLastSeenAtKey, ownerUserId),
      value.toUtc().toIso8601String(),
    );
  }

  @override
  Future<WorkoutSessionState?> fetchActiveSessionDraft(
    String instanceId, {
    String? ownerUserId,
  }) async {
    final key = _scopedStateKey(
      '$_activeSessionDraftKey:$instanceId',
      ownerUserId,
    );
    final raw = await _fetchStringState(key);
    if (raw == null) {
      return null;
    }
    return WorkoutSessionState.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  @override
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

  @override
  Future<void> clearActiveSessionDraft(
    String instanceId, {
    String? ownerUserId,
  }) async {
    await _clearStateByKey(
      _scopedStateKey('$_activeSessionDraftKey:$instanceId', ownerUserId),
    );
  }

  @override
  Future<StoredTrainingInstance?> fetchActiveInstance() async {
    return fetchActiveInstanceForUser(null);
  }

  @override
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

  @override
  Future<UserContentDocument> saveUserContent(
    UserContentDocument document, {
    int? expectedVersion,
    String? syncStatus,
    String? deviceId,
  }) => _saveUserContentWeb(
    document,
    expectedVersion: expectedVersion,
    syncStatus: syncStatus,
    deviceId: deviceId,
    preserveRemoteVersion: false,
  );

  @override
  Future<List<UserContentDocument>> saveUserContentsAtomically(
    List<UserContentDocument> documents, {
    Map<String, int?> expectedVersions = const {},
    String? deviceId,
  }) async {
    for (final document in documents) {
      UserContentValidation.validateDocument(document);
    }
    return store.runInTransaction(
      [WebStoreNames.userContent, WebStoreNames.syncQueue],
      () async {
        final saved = <UserContentDocument>[];
        for (final document in documents) {
          saved.add(
            await _saveUserContentWeb(
              document,
              expectedVersion: expectedVersions[document.id],
              syncStatus: null,
              deviceId: deviceId,
              preserveRemoteVersion: false,
            ),
          );
        }
        return saved;
      },
    );
  }

  @override
  Future<UserContentDocument> saveRemoteUserContent(
    UserContentDocument document,
  ) => _saveUserContentWeb(
    document,
    expectedVersion: null,
    syncStatus: document.syncStatus,
    deviceId: document.lastModifiedByDeviceId,
    preserveRemoteVersion: true,
  );

  Future<UserContentDocument> _saveUserContentWeb(
    UserContentDocument document, {
    required int? expectedVersion,
    required String? syncStatus,
    required String? deviceId,
    required bool preserveRemoteVersion,
  }) async {
    UserContentValidation.validateDocument(document);
    final key = _userContentKey(document.kind, document.id);
    late Map<String, dynamic> doc;
    await store.runInTransaction(
      [WebStoreNames.userContent, WebStoreNames.syncQueue],
      () async {
        final existing = await store.getRecord(WebStoreNames.userContent, key);
        if (existing != null &&
            (existing['kindKey'] != document.kind.name ||
                (document.ownerUserId != null &&
                    existing['ownerUserId'] != null &&
                    existing['ownerUserId'] != document.ownerUserId))) {
          throw StateError('User content identity is already in use.');
        }
        if (expectedVersion != null &&
            (existing?['version'] as int? ?? 0) != expectedVersion) {
          throw StateError('User content changed before it could be saved.');
        }
        final now = DateTime.now();
        final owner =
            document.ownerUserId ?? existing?['ownerUserId'] as String?;
        doc = <String, dynamic>{
          'contentKey': key,
          'contentId': document.id,
          'kindKey': document.kind.name,
          'ownerUserId': owner,
          'rawJsonPayload': jsonEncode(document.payload),
          'createdAt': preserveRemoteVersion
              ? serializeStoredDateTime(document.createdAt)
              : existing?['createdAt'] ??
                    serializeStoredDateTime(document.createdAt),
          'lastModifiedAt': serializeStoredDateTime(
            preserveRemoteVersion ? document.updatedAt : now,
          ),
          'deletedAt': serializeStoredDateTime(document.deletedAt),
          'lastSyncedAt':
              serializeStoredDateTime(document.lastSyncedAt) ??
              existing?['lastSyncedAt'],
          'version': preserveRemoteVersion
              ? document.version
              : (existing?['version'] as int? ?? 0) + 1,
          'syncStatusKey': syncStatus ?? _defaultSyncStatus(owner),
          'lastModifiedByDeviceId':
              deviceId ??
              document.lastModifiedByDeviceId ??
              existing?['lastModifiedByDeviceId'],
        };
        await store.putRecord(WebStoreNames.userContent, key, doc);
        await _enqueueSync(
          entityType: SyncEntityTypes.userContent,
          entityId: document.id,
          operationType: document.deletedAt == null
              ? SyncOperationTypes.upsert
              : SyncOperationTypes.delete,
          ownerUserId: owner,
          syncStatus: doc['syncStatusKey'] as String,
        );
      },
    );
    return _userContentFromDoc(doc);
  }

  @override
  Future<UserContentDocument?> fetchUserContent(
    String id, {
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    final docs = await store.getAllRecords(WebStoreNames.userContent);
    for (final doc in docs) {
      if (doc['contentId'] == id &&
          _ownerMatches(doc['ownerUserId'] as String?, ownerUserId) &&
          (includeDeleted || parseStoredDateTime(doc['deletedAt']) == null)) {
        return _userContentFromDoc(doc);
      }
    }
    return null;
  }

  @override
  Future<UserContentDocument?> fetchUserContentOfKind(
    String id, {
    required UserContentKind kind,
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    final doc = await store.getRecord(
      WebStoreNames.userContent,
      _userContentKey(kind, id),
    );
    if (doc == null ||
        !_ownerMatches(doc['ownerUserId'] as String?, ownerUserId) ||
        (!includeDeleted && parseStoredDateTime(doc['deletedAt']) != null)) {
      return null;
    }
    return _userContentFromDoc(doc);
  }

  @override
  Future<List<UserContentDocument>> fetchUserContents(
    UserContentKind kind, {
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    final docs = await store.getAllRecords(WebStoreNames.userContent);
    final result = docs
        .where(
          (doc) =>
              doc['kindKey'] == kind.name &&
              _ownerMatches(doc['ownerUserId'] as String?, ownerUserId) &&
              (includeDeleted || parseStoredDateTime(doc['deletedAt']) == null),
        )
        .map(_userContentFromDoc)
        .toList();
    result.sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    return result;
  }

  @override
  Future<void> deleteUserContent(
    String id, {
    required UserContentKind kind,
    String? ownerUserId,
    int? expectedVersion,
  }) async {
    final key = _userContentKey(kind, id);
    await store.runInTransaction(
      [WebStoreNames.userContent, WebStoreNames.syncQueue],
      () async {
        final existing = await store.getRecord(WebStoreNames.userContent, key);
        if (existing == null ||
            parseStoredDateTime(existing['deletedAt']) != null ||
            !_ownerMatches(existing['ownerUserId'] as String?, ownerUserId)) {
          throw StateError('User content is not available.');
        }
        if (expectedVersion != null && existing['version'] != expectedVersion) {
          throw StateError('User content changed before it could be deleted.');
        }
        final now = DateTime.now();
        final doc = Map<String, dynamic>.from(existing)
          ..['deletedAt'] = serializeStoredDateTime(now)
          ..['lastModifiedAt'] = serializeStoredDateTime(now)
          ..['version'] = (existing['version'] as int? ?? 0) + 1
          ..['syncStatusKey'] = ownerUserId == null
              ? SyncStatusKeys.localOnly
              : SyncStatusKeys.pendingDelete;
        await store.putRecord(WebStoreNames.userContent, key, doc);
        await _enqueueSync(
          entityType: SyncEntityTypes.userContent,
          entityId: id,
          operationType: SyncOperationTypes.delete,
          ownerUserId: existing['ownerUserId'] as String?,
          syncStatus: doc['syncStatusKey'] as String,
        );
      },
    );
  }

  UserContentDocument _userContentFromDoc(Map<String, dynamic> doc) =>
      UserContentDocument(
        id: doc['contentId'] as String,
        kind: UserContentKind.values.byName(doc['kindKey'] as String),
        payload: (jsonDecode(doc['rawJsonPayload'] as String) as Map)
            .cast<String, dynamic>(),
        ownerUserId: doc['ownerUserId'] as String?,
        createdAt: parseStoredDateTime(doc['createdAt']) ?? DateTime.now(),
        updatedAt: parseStoredDateTime(doc['lastModifiedAt']) ?? DateTime.now(),
        deletedAt: parseStoredDateTime(doc['deletedAt']),
        version: doc['version'] as int? ?? 1,
        syncStatus: doc['syncStatusKey'] as String? ?? SyncStatusKeys.localOnly,
        lastSyncedAt: parseStoredDateTime(doc['lastSyncedAt']),
        lastModifiedByDeviceId: doc['lastModifiedByDeviceId'] as String?,
      );

  String _userContentKey(UserContentKind kind, String id) => '${kind.name}:$id';

  @override
  Future<StoredTrainingInstance?> fetchInstanceForTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final docs = await store.getAllRecords(WebStoreNames.instances);
    final filtered = docs
        .where(
          (doc) =>
              parseStoredDateTime(doc['deletedAt']) == null &&
              doc['templateId'] == templateId &&
              _ownerMatches(doc['ownerUserId'] as String?, ownerUserId),
        )
        .toList();
    if (filtered.isEmpty) {
      return null;
    }
    final activeId = await fetchActiveInstanceIdForUser(ownerUserId);
    filtered.sort(
      (a, b) => a['instanceId'] == activeId
          ? -1
          : b['instanceId'] == activeId
          ? 1
          : (parseStoredDateTime(b['createdAt']) ??
                    DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  parseStoredDateTime(a['createdAt']) ??
                      DateTime.fromMillisecondsSinceEpoch(0),
                ),
    );
    return storedTrainingInstanceFromDoc(filtered.first);
  }

  @override
  Future<TrainingMaxSetupRequirement?> activationRequirementForTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    await ensureDefaultProgramSeeded();
    final existing = await fetchInstanceForTemplate(
      templateId,
      ownerUserId: ownerUserId,
    );
    if (existing != null) {
      return null;
    }
    final template = (await fetchTemplate(templateId))!;
    if (template.requiredTrainingMaxKeys.isEmpty) {
      return null;
    }
    return TrainingMaxSetupRequirement(
      templateId: template.id,
      templateName: template.name,
      liftKeys: template.requiredTrainingMaxKeys,
    );
  }

  @override
  Future<StoredTrainingInstance> activateTemplate(
    String templateId, {
    TrainingMaxProfile trainingMaxProfile = TrainingMaxProfile.empty,
    PlanStartLoadReview? planStartLoadReview,
    String? ownerUserId,
  }) async {
    await ensureDefaultProgramSeeded();
    final existing = await fetchInstanceForTemplate(
      templateId,
      ownerUserId: ownerUserId,
    );
    if (existing != null) {
      await saveActiveInstanceIdForUser(existing.instanceId, ownerUserId);
      return existing;
    }
    final template = (await fetchTemplate(templateId))!;
    if (template.requiredTrainingMaxKeys.isNotEmpty &&
        trainingMaxProfile.isEmpty) {
      throw StateError(
        'Training max setup required before activating ${template.name}.',
      );
    }

    final instance = StoredTrainingInstance(
      instanceId: _defaultInstanceIdForTemplate(
        templateId,
        ownerUserId: ownerUserId,
      ),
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
    await saveActiveInstanceIdForUser(instance.instanceId, ownerUserId);
    return instance;
  }

  @override
  Future<void> saveInstance(
    StoredTrainingInstance data, {
    String? syncStatus,
    String? deviceId,
  }) async {
    final existing = await store.getRecord(
      WebStoreNames.instances,
      data.instanceId,
    );
    final resolvedOwnerUserId =
        data.ownerUserId ?? existing?['ownerUserId'] as String?;
    final resolvedSyncStatus =
        syncStatus ??
        (data.syncStatus.isEmpty
            ? _defaultSyncStatus(resolvedOwnerUserId)
            : data.syncStatus);
    final doc = <String, dynamic>{
      'instanceId': data.instanceId,
      'templateId': data.templateId,
      'currentStatesJson': data.states.map((state) => state.toJson()).toList(),
      'trainingMaxProfileJson': data.trainingMaxProfile.toJson(),
      'engineStateJson': data.engineState,
      'currentWorkoutIndex': data.currentWorkoutIndex,
      'ownerUserId': resolvedOwnerUserId,
      'createdAt':
          existing?['createdAt'] as String? ??
          serializeStoredDateTime(DateTime.now()),
      'lastModifiedAt': serializeStoredDateTime(DateTime.now()),
      'deletedAt': serializeStoredDateTime(data.deletedAt),
      'lastSyncedAt': serializeStoredDateTime(data.lastSyncedAt),
      'version':
          (existing?['version'] as int? ?? data.version) +
          (existing == null ? 0 : 1),
      'syncStatusKey': resolvedSyncStatus,
      'lastModifiedByDeviceId':
          deviceId ??
          data.lastModifiedByDeviceId ??
          existing?['lastModifiedByDeviceId'],
    };
    await store.putRecord(WebStoreNames.instances, data.instanceId, doc);
    await _enqueueSync(
      entityType: SyncEntityTypes.instance,
      entityId: data.instanceId,
      ownerUserId: resolvedOwnerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: resolvedSyncStatus,
    );
  }

  @override
  Future<void> saveRemoteInstance(StoredTrainingInstance data) async {
    final doc = <String, dynamic>{
      'instanceId': data.instanceId,
      'templateId': data.templateId,
      'currentStatesJson': data.states.map((state) => state.toJson()).toList(),
      'trainingMaxProfileJson': data.trainingMaxProfile.toJson(),
      'engineStateJson': data.engineState,
      'currentWorkoutIndex': data.currentWorkoutIndex,
      'ownerUserId': data.ownerUserId,
      'createdAt': serializeStoredDateTime(data.createdAt),
      'lastModifiedAt': serializeStoredDateTime(data.updatedAt),
      'deletedAt': serializeStoredDateTime(data.deletedAt),
      'lastSyncedAt': serializeStoredDateTime(data.lastSyncedAt),
      'version': data.version,
      'syncStatusKey': data.syncStatus,
      'lastModifiedByDeviceId': data.lastModifiedByDeviceId,
    };
    await store.putRecord(WebStoreNames.instances, data.instanceId, doc);
  }

  @override
  Future<StoredTrainingInstance> updateInstanceEngineState({
    required String instanceId,
    required String? ownerUserId,
    required int expectedVersion,
    required Map<String, dynamic> engineState,
    int? currentWorkoutIndex,
    List<TrainingState>? states,
  }) async {
    late Map<String, dynamic> updated;
    await store.runInTransaction(
      [WebStoreNames.instances, WebStoreNames.syncQueue],
      () async {
        final existing = await store.getRecord(
          WebStoreNames.instances,
          instanceId,
        );
        if (existing == null ||
            parseStoredDateTime(existing['deletedAt']) != null ||
            !_ownerMatches(existing['ownerUserId'] as String?, ownerUserId) ||
            existing['version'] != expectedVersion) {
          throw StateError('Training schedule changed. Reload and try again.');
        }
        updated = Map<String, dynamic>.from(existing)
          ..['engineStateJson'] = engineState
          ..['currentWorkoutIndex'] =
              currentWorkoutIndex ?? existing['currentWorkoutIndex']
          ..['currentStatesJson'] =
              states?.map((state) => state.toJson()).toList() ??
              existing['currentStatesJson']
          ..['lastModifiedAt'] = serializeStoredDateTime(DateTime.now())
          ..['version'] = expectedVersion + 1
          ..['syncStatusKey'] = _defaultSyncStatus(ownerUserId);
        await store.putRecord(WebStoreNames.instances, instanceId, updated);
        await _enqueueSync(
          entityType: SyncEntityTypes.instance,
          entityId: instanceId,
          ownerUserId: ownerUserId,
          operationType: SyncOperationTypes.upsert,
          syncStatus: updated['syncStatusKey'] as String,
        );
      },
    );
    return storedTrainingInstanceFromDoc(updated);
  }

  @override
  Future<T> trainingTransaction<T>(Future<T> Function() operation) async {
    late T result;
    await store.runInTransaction(
      [
        WebStoreNames.instances,
        WebStoreNames.workoutLogs,
        WebStoreNames.appState,
        WebStoreNames.syncQueue,
        WebStoreNames.templates,
        WebStoreNames.userContent,
      ],
      () async {
        result = await operation();
      },
    );
    return result;
  }

  @override
  Future<T> cardioTransaction<T>(Future<T> Function() operation) =>
      store.runInTransaction([
        WebStoreNames.userContent,
        WebStoreNames.syncQueue,
        WebStoreNames.cardioLocal,
      ], operation);

  @override
  Future<StoredTrainingInstance?> fetchInstance(String instanceId) async {
    final doc = await store.getRecord(WebStoreNames.instances, instanceId);
    if (doc == null) {
      return null;
    }
    return storedTrainingInstanceFromDoc(doc);
  }

  @override
  Future<void> deleteInstance(String instanceId, {String? ownerUserId}) async {
    final existing = await store.getRecord(WebStoreNames.instances, instanceId);
    if (existing == null ||
        parseStoredDateTime(existing['deletedAt']) != null ||
        !_ownerMatches(existing['ownerUserId'] as String?, ownerUserId)) {
      throw StateError('Training instance cannot be deleted.');
    }
    existing['deletedAt'] = serializeStoredDateTime(DateTime.now());
    existing['lastModifiedAt'] = serializeStoredDateTime(DateTime.now());
    existing['version'] = (existing['version'] as int? ?? 0) + 1;
    existing['syncStatusKey'] = SyncStatusKeys.pendingDelete;
    await store.putRecord(WebStoreNames.instances, instanceId, existing);
    await _enqueueSync(
      entityType: SyncEntityTypes.instance,
      entityId: instanceId,
      ownerUserId: existing['ownerUserId'] as String?,
      operationType: SyncOperationTypes.delete,
      syncStatus: SyncStatusKeys.pendingDelete,
    );
  }

  @override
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
    return store.runInTransaction(
      [
        WebStoreNames.workoutLogs,
        WebStoreNames.instances,
        WebStoreNames.syncQueue,
      ],
      () async {
        final instanceDoc = await store.getRecord(
          WebStoreNames.instances,
          expectedInstance.instanceId,
        );
        if (instanceDoc == null ||
            parseStoredDateTime(instanceDoc['deletedAt']) != null ||
            instanceDoc['ownerUserId'] != ownerUserId) {
          throw StateError(
            'The active training instance is no longer available.',
          );
        }
        final current = storedTrainingInstanceFromDoc(instanceDoc);
        final existingDoc = await store.getRecord(
          WebStoreNames.workoutLogs,
          logRecord.logId,
        );
        if (existingDoc != null) {
          if (parseStoredDateTime(existingDoc['deletedAt']) != null ||
              existingDoc['ownerUserId'] != ownerUserId) {
            throw StateError(
              'The workout conclusion ID is no longer available.',
            );
          }
          final existingLog = workoutLogFromDoc(existingDoc);
          validateMatchingWorkoutConclusion(existingLog, logRecord);
          if (instanceMatchesWorkoutProgressionSnapshot(
            current,
            existingLog.postConclusionSnapshot!,
          )) {
            return false;
          }
        }

        if (current.version != expectedInstance.version ||
            !instanceMatchesWorkoutProgressionSnapshot(
              current,
              logRecord.preConclusionSnapshot!,
            )) {
          throw StateError(
            'The training instance changed before the workout could be saved.',
          );
        }

        final resolvedSyncStatus =
            syncStatus ?? _defaultSyncStatus(ownerUserId);
        if (existingDoc == null) {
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
      },
    );
  }

  @override
  Future<void> logWorkout(
    WorkoutLog logRecord, {
    String? ownerUserId,
    String? syncStatus,
    String? deviceId,
  }) async {
    final resolvedLog = logRecord.logId.isEmpty
        ? logRecord.copyWith(
            logId:
                '${logRecord.instanceId}_${logRecord.workoutId}_${logRecord.completedAt.millisecondsSinceEpoch}',
          )
        : logRecord;
    final logId = resolvedLog.logId;
    final existing = await store.getRecord(WebStoreNames.workoutLogs, logId);
    final resolvedOwnerUserId =
        ownerUserId ?? existing?['ownerUserId'] as String?;
    final resolvedSyncStatus =
        syncStatus ?? _defaultSyncStatus(resolvedOwnerUserId);
    final doc = <String, dynamic>{
      'logId': logId,
      'instanceId': resolvedLog.instanceId,
      'workoutId': resolvedLog.workoutId,
      'workoutName': resolvedLog.workoutName,
      'ownerUserId': resolvedOwnerUserId,
      'rawJsonPayload': jsonEncode(resolvedLog.toJson()),
      'completedAt': serializeStoredDateTime(resolvedLog.completedAt),
      'deletedAt': null,
      'lastSyncedAt': existing?['lastSyncedAt'],
      'version': (existing?['version'] as int? ?? 0) + 1,
      'syncStatusKey': resolvedSyncStatus,
      'lastModifiedByDeviceId': deviceId ?? existing?['lastModifiedByDeviceId'],
    };
    await store.putRecord(WebStoreNames.workoutLogs, logId, doc);
    await _enqueueSync(
      entityType: SyncEntityTypes.workoutLog,
      entityId: logId,
      ownerUserId: resolvedOwnerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: resolvedSyncStatus,
    );
  }

  @override
  Future<bool> workoutLogIdReserved(String id) async =>
      await store.getRecord(WebStoreNames.workoutLogs, id) != null;

  @override
  Future<WorkoutLog?> fetchWorkoutLogById(
    String logId, {
    String? ownerUserId,
  }) async {
    final doc = await store.getRecord(WebStoreNames.workoutLogs, logId);
    if (doc == null ||
        parseStoredDateTime(doc['deletedAt']) != null ||
        !_ownerMatches(doc['ownerUserId'] as String?, ownerUserId)) {
      return null;
    }
    return workoutLogFromDoc(doc);
  }

  @override
  Future<void> updateWorkoutLog(
    WorkoutLog logRecord, {
    String? ownerUserId,
    String? syncStatus,
    String? deviceId,
  }) async {
    final existing = await store.getRecord(
      WebStoreNames.workoutLogs,
      logRecord.logId,
    );
    if (existing == null) {
      throw StateError('Workout log not found: ${logRecord.logId}');
    }
    final resolvedOwnerUserId =
        ownerUserId ?? existing['ownerUserId'] as String?;
    final resolvedSyncStatus =
        syncStatus ?? _defaultSyncStatus(resolvedOwnerUserId);
    final doc = <String, dynamic>{
      'logId': logRecord.logId,
      'instanceId': logRecord.instanceId,
      'workoutId': logRecord.workoutId,
      'workoutName': logRecord.workoutName,
      'ownerUserId': resolvedOwnerUserId,
      'rawJsonPayload': jsonEncode(logRecord.toJson()),
      'completedAt': serializeStoredDateTime(logRecord.completedAt),
      'deletedAt': existing['deletedAt'],
      'lastSyncedAt': existing['lastSyncedAt'],
      'version': (existing['version'] as int? ?? 0) + 1,
      'syncStatusKey': resolvedSyncStatus,
      'lastModifiedByDeviceId': deviceId ?? existing['lastModifiedByDeviceId'],
    };
    await store.putRecord(WebStoreNames.workoutLogs, logRecord.logId, doc);
    await _enqueueSync(
      entityType: SyncEntityTypes.workoutLog,
      entityId: logRecord.logId,
      ownerUserId: resolvedOwnerUserId,
      operationType: SyncOperationTypes.upsert,
      syncStatus: resolvedSyncStatus,
    );
  }

  @override
  Future<void> deleteWorkoutLog(String logId, {String? ownerUserId}) async {
    final existing = await store.getRecord(WebStoreNames.workoutLogs, logId);
    if (existing == null ||
        parseStoredDateTime(existing['deletedAt']) != null ||
        !_ownerMatches(existing['ownerUserId'] as String?, ownerUserId)) {
      return;
    }

    existing['deletedAt'] = serializeStoredDateTime(DateTime.now());
    existing['version'] = (existing['version'] as int? ?? 0) + 1;
    existing['syncStatusKey'] = SyncStatusKeys.pendingDelete;
    await store.putRecord(WebStoreNames.workoutLogs, logId, existing);
    await _enqueueSync(
      entityType: SyncEntityTypes.workoutLog,
      entityId: logId,
      ownerUserId: existing['ownerUserId'] as String?,
      operationType: SyncOperationTypes.delete,
      syncStatus: existing['syncStatusKey'] as String,
    );
  }

  @override
  Future<bool> hasWorkoutHistoryForInstance(
    String instanceId, {
    String? ownerUserId,
  }) async {
    final docs = await store.getAllRecords(WebStoreNames.workoutLogs);
    return docs.any(
      (doc) =>
          doc['instanceId'] == instanceId &&
          _ownerMatches(doc['ownerUserId'] as String?, ownerUserId),
    );
  }

  @override
  Future<List<WorkoutLog>> fetchWorkoutLogs(
    String instanceId, {
    String? ownerUserId,
  }) async {
    final docs = await store.getAllRecords(WebStoreNames.workoutLogs);
    final logs = docs
        .where(
          (doc) =>
              doc['instanceId'] == instanceId &&
              parseStoredDateTime(doc['deletedAt']) == null &&
              _ownerMatches(doc['ownerUserId'] as String?, ownerUserId),
        )
        .map(workoutLogFromDoc)
        .toList();
    logs.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return logs;
  }

  @override
  Future<List<WorkoutLog>> fetchAllWorkoutLogs({String? ownerUserId}) async {
    final docs = await store.getAllRecords(WebStoreNames.workoutLogs);
    final logs = docs
        .where(
          (doc) =>
              parseStoredDateTime(doc['deletedAt']) == null &&
              _ownerMatches(doc['ownerUserId'] as String?, ownerUserId),
        )
        .map(workoutLogFromDoc)
        .toList();
    logs.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return logs;
  }

  @override
  Future<String> fetchOrCreateDeviceId() async {
    final existing = await _fetchStringState(_deviceIdStateKey);
    if (existing != null) {
      return existing;
    }
    final deviceId = const Uuid().v4();
    await _saveStringState(_deviceIdStateKey, deviceId);
    return deviceId;
  }

  @override
  Future<void> claimLocalDataForUser(String ownerUserId) async {
    final now = serializeStoredDateTime(DateTime.now());
    final localActiveInstanceId = await fetchActiveInstanceIdForUser(null);
    final userActiveInstanceId = await fetchActiveInstanceIdForUser(
      ownerUserId,
    );
    final remappedInstanceIds = <String, String>{};
    final templateDocs = await store.getAllRecords(WebStoreNames.templates);
    for (final doc in templateDocs) {
      if (doc['isBuiltIn'] == true || doc['ownerUserId'] != null) {
        continue;
      }
      doc['ownerUserId'] = ownerUserId;
      doc['syncStatusKey'] = SyncStatusKeys.pendingUpload;
      doc['lastModifiedAt'] = now;
      await store.putRecord(
        WebStoreNames.templates,
        doc['templateId'] as String,
        doc,
      );
      await _enqueueSync(
        entityType: SyncEntityTypes.template,
        entityId: doc['templateId'] as String,
        ownerUserId: ownerUserId,
        operationType: SyncOperationTypes.upsert,
        syncStatus: SyncStatusKeys.pendingUpload,
      );
    }

    final instanceDocs = await store.getAllRecords(WebStoreNames.instances);
    for (final doc in instanceDocs) {
      if (doc['ownerUserId'] != null) {
        continue;
      }
      final oldInstanceId = doc['instanceId'] as String;
      final scopedInstanceId = _scopedInstanceIdForUser(
        oldInstanceId,
        ownerUserId,
      );
      if (scopedInstanceId != oldInstanceId) {
        doc['instanceId'] = scopedInstanceId;
        remappedInstanceIds[oldInstanceId] = scopedInstanceId;
        await store.deleteRecord(
          WebStoreNames.syncQueue,
          '${SyncEntityTypes.instance}:$oldInstanceId',
        );
      }
      doc['ownerUserId'] = ownerUserId;
      doc['syncStatusKey'] = SyncStatusKeys.pendingUpload;
      doc['lastModifiedAt'] = now;
      await store.putRecord(
        WebStoreNames.instances,
        doc['instanceId'] as String,
        doc,
      );
      if (scopedInstanceId != oldInstanceId) {
        await store.deleteRecord(WebStoreNames.instances, oldInstanceId);
      }
      await _enqueueSync(
        entityType: SyncEntityTypes.instance,
        entityId: doc['instanceId'] as String,
        ownerUserId: ownerUserId,
        operationType: SyncOperationTypes.upsert,
        syncStatus: SyncStatusKeys.pendingUpload,
      );
    }

    final logDocs = await store.getAllRecords(WebStoreNames.workoutLogs);
    for (final doc in logDocs) {
      if (doc['ownerUserId'] != null) {
        continue;
      }
      final remappedInstanceId =
          remappedInstanceIds[doc['instanceId'] as String?];
      if (remappedInstanceId != null) {
        doc['instanceId'] = remappedInstanceId;
        doc['rawJsonPayload'] = _remapWorkoutLogInstanceId(
          doc['rawJsonPayload'] as String,
          remappedInstanceId,
        );
      }
      doc['ownerUserId'] = ownerUserId;
      doc['syncStatusKey'] = SyncStatusKeys.pendingUpload;
      await store.putRecord(
        WebStoreNames.workoutLogs,
        doc['logId'] as String,
        doc,
      );
      await _enqueueSync(
        entityType: SyncEntityTypes.workoutLog,
        entityId: doc['logId'] as String,
        ownerUserId: ownerUserId,
        operationType: SyncOperationTypes.upsert,
        syncStatus: SyncStatusKeys.pendingUpload,
      );
    }

    final userContentDocs = await store.getAllRecords(
      WebStoreNames.userContent,
    );
    for (final doc in userContentDocs) {
      if (doc['ownerUserId'] != null) continue;
      doc['ownerUserId'] = ownerUserId;
      doc['syncStatusKey'] = parseStoredDateTime(doc['deletedAt']) == null
          ? SyncStatusKeys.pendingUpload
          : SyncStatusKeys.pendingDelete;
      doc['lastModifiedAt'] = now;
      await store.putRecord(
        WebStoreNames.userContent,
        doc['contentKey'] as String,
        doc,
      );
      await _enqueueSync(
        entityType: SyncEntityTypes.userContent,
        entityId: doc['contentId'] as String,
        ownerUserId: ownerUserId,
        operationType: parseStoredDateTime(doc['deletedAt']) == null
            ? SyncOperationTypes.upsert
            : SyncOperationTypes.delete,
        syncStatus: doc['syncStatusKey'] as String,
      );
    }

    final remappedActiveInstanceId = remappedInstanceIds[localActiveInstanceId];
    if (userActiveInstanceId == null && remappedActiveInstanceId != null) {
      await saveActiveInstanceIdForUser(remappedActiveInstanceId, ownerUserId);
    }
  }

  bool _templateVisibleToUser(Map<String, dynamic> doc, String? ownerUserId) {
    if (parseStoredDateTime(doc['deletedAt']) != null) {
      return false;
    }
    if (doc['isBuiltIn'] == true) {
      return true;
    }
    return _ownerMatches(doc['ownerUserId'] as String?, ownerUserId);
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

  Future<String?> _fetchStringState(String stateKey) async {
    final doc = await store.getRecord(WebStoreNames.appState, stateKey);
    return doc?['stringValue'] as String?;
  }

  Future<void> _saveStringState(String stateKey, String value) async {
    await store.putRecord(WebStoreNames.appState, stateKey, {
      'stateKey': stateKey,
      'stringValue': value,
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    });
  }

  Future<void> _clearStateByKey(String stateKey) async {
    await store.deleteRecord(WebStoreNames.appState, stateKey);
  }

  Future<int> _instanceCountForTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final docs = await store.getAllRecords(WebStoreNames.instances);
    return docs
        .where(
          (doc) =>
              parseStoredDateTime(doc['deletedAt']) == null &&
              doc['templateId'] == templateId &&
              _ownerMatches(doc['ownerUserId'] as String?, ownerUserId),
        )
        .length;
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
    final queueKey = '$entityType:$entityId';
    final existing = await store.getRecord(WebStoreNames.syncQueue, queueKey);
    final queueDoc = <String, dynamic>{
      'queueKey': queueKey,
      'ownerUserId': ownerUserId,
      'entityType': entityType,
      'entityId': entityId,
      'operationType': operationType,
      'createdAt':
          existing?['createdAt'] as String? ??
          serializeStoredDateTime(DateTime.now()),
      'updatedAt': serializeStoredDateTime(DateTime.now()),
    };
    await store.putRecord(WebStoreNames.syncQueue, queueKey, queueDoc);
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
