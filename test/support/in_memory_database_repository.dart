import 'dart:convert';

import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/sync/sync_models.dart';
import 'package:fittin_v2/src/data/seeds/gzclp_seed.dart';
import 'package:fittin_v2/src/data/seeds/jacked_and_tan_seed.dart';
import 'package:fittin_v2/src/data/seeds/tsa_intermediate_seed.dart';
import 'package:fittin_v2/src/data/seeds/seed_utils.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/domain/models/workout_log.dart';
import 'package:fittin_v2/src/domain/plan_start_load_review.dart';
import 'package:fittin_v2/src/domain/one_rep_max.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/domain/models/training_max.dart';
import 'package:fittin_v2/src/domain/models/training_state.dart';
import 'package:fittin_v2/src/domain/models/user_content.dart';
import 'package:fittin_v2/src/domain/weight_tools.dart';
import 'package:fittin_v2/src/domain/user_content_validation.dart';

class InMemoryDatabaseRepository extends DatabaseRepository {
  @override
  Future<T> trainingTransaction<T>(Future<T> Function() operation) async {
    final instances = Map<String, StoredTrainingInstance>.from(_instances);
    final logs = List<WorkoutLog>.from(_workoutLogs);
    try {
      return await operation();
    } catch (_) {
      _instances
        ..clear()
        ..addAll(instances);
      _workoutLogs
        ..clear()
        ..addAll(logs);
      rethrow;
    }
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
    final existing = _instances[instanceId];
    if (existing == null ||
        existing.ownerUserId != ownerUserId ||
        existing.version != expectedVersion) {
      throw StateError('Training schedule changed. Reload and try again.');
    }
    final updated = existing.copyWith(
      engineState: engineState,
      currentWorkoutIndex: currentWorkoutIndex ?? existing.currentWorkoutIndex,
      states: states ?? existing.states,
      version: existing.version + 1,
    );
    _instances[instanceId] = updated;
    return updated;
  }

  final Map<String, StoredTemplateRecord> _templates = {};
  final Map<String, StoredTrainingInstance> _instances = {};
  final Map<String, String?> _activeInstanceIdsByOwner = {};
  AppLocale _appLocale = AppLocale.en;
  OneRepMaxFormula _analyticsFormula = OneRepMaxFormula.epley;
  final List<WorkoutLog> _workoutLogs = [];
  final Map<String, UserContentDocument> _userContent = {};
  final Map<String, WorkoutSessionState> _sessionDrafts = {};
  String? _deviceId;
  double _glassOpacity = 0.3;
  double _kgBarWeight = defaultKgBarWeight;
  double _lbBarWeight = defaultLbBarWeight;
  String? _homeDisplayName;
  DateTime? _homeMilestonesLastSeenAt;

  String _ownerScope(String? ownerUserId) => ownerUserId ?? '__local__';
  String _userContentKey(UserContentKind kind, String id) => '${kind.name}:$id';

  @override
  Future<void> ensureDefaultProgramSeeded() async {
    await saveTemplate(await GzclpSeed.loadTemplate(), isBuiltIn: true);
    await saveTemplate(await JackedAndTanSeed.loadTemplate(), isBuiltIn: true);
    await saveTemplate(
      await TsaIntermediateSeed.loadTemplate(),
      isBuiltIn: true,
    );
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
    final existing = _templates[template.id];
    final now = DateTime.now();
    _templates[template.id] = StoredTemplateRecord(
      template: template,
      isBuiltIn: existing?.isBuiltIn ?? isBuiltIn,
      sourceTemplateId: existing?.sourceTemplateId ?? sourceTemplateId,
      createdAt: existing?.createdAt ?? now,
      lastModifiedAt: now,
      instanceCount: existing?.instanceCount ?? 0,
      ownerUserId: existing?.ownerUserId ?? ownerUserId,
      version: (existing?.version ?? 0) + 1,
      syncStatus:
          syncStatus ?? (ownerUserId == null ? 'local_only' : 'pending_upload'),
      lastModifiedByDeviceId: deviceId,
    );
  }

  @override
  Future<PlanTemplate?> fetchTemplate(String templateId) async {
    return _templates[templateId]?.template;
  }

  @override
  Future<StoredTemplateRecord?> fetchStoredTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final record = _templates[templateId];
    if (record == null) {
      return null;
    }
    if (!record.isBuiltIn && record.ownerUserId != ownerUserId) {
      return null;
    }

    return StoredTemplateRecord(
      template: record.template,
      isBuiltIn: record.isBuiltIn,
      sourceTemplateId: record.sourceTemplateId,
      createdAt: record.createdAt,
      lastModifiedAt: record.lastModifiedAt,
      instanceCount: _instances.values
          .where(
            (instance) =>
                instance.templateId == templateId &&
                instance.ownerUserId == ownerUserId,
          )
          .length,
      ownerUserId: record.ownerUserId,
      version: record.version,
      syncStatus: record.syncStatus,
      lastSyncedAt: record.lastSyncedAt,
      lastModifiedByDeviceId: record.lastModifiedByDeviceId,
    );
  }

  @override
  Future<List<StoredTemplateRecord>> fetchTemplates({
    String? ownerUserId,
  }) async {
    final records = await Future.wait(
      _templates.keys.map(
        (key) => fetchStoredTemplate(key, ownerUserId: ownerUserId),
      ),
    );
    final nonNullRecords = records.whereType<StoredTemplateRecord>().toList();
    nonNullRecords.sort((a, b) {
      if (a.isBuiltIn != b.isBuiltIn) {
        return a.isBuiltIn ? -1 : 1;
      }
      return a.template.name.compareTo(b.template.name);
    });
    return nonNullRecords;
  }

  @override
  Future<void> deleteTemplate(String templateId, {String? ownerUserId}) async {
    final record = _templates[templateId];
    if (record == null ||
        record.isBuiltIn ||
        record.ownerUserId != ownerUserId ||
        _instances.values.any(
          (instance) =>
              instance.templateId == templateId &&
              instance.ownerUserId == ownerUserId,
        )) {
      throw StateError('Template cannot be deleted.');
    }
    _templates.remove(templateId);
  }

  @override
  Future<void> saveInstance(
    StoredTrainingInstance data, {
    String? syncStatus,
    String? deviceId,
  }) async {
    _instances[data.instanceId] = data;
  }

  @override
  Future<StoredTrainingInstance?> fetchInstance(String instanceId) async {
    return _instances[instanceId];
  }

  @override
  Future<void> deleteInstance(String instanceId, {String? ownerUserId}) async {
    final instance = _instances[instanceId];
    if (instance == null || instance.ownerUserId != ownerUserId) {
      throw StateError('Training instance cannot be deleted.');
    }
    _instances.remove(instanceId);
  }

  @override
  Future<String?> fetchActiveInstanceId() async {
    return fetchActiveInstanceIdForUser(null);
  }

  @override
  Future<void> saveActiveInstanceId(String instanceId) async {
    return saveActiveInstanceIdForUser(instanceId, null);
  }

  @override
  Future<String?> fetchActiveInstanceIdForUser(String? ownerUserId) async {
    return _activeInstanceIdsByOwner[_ownerScope(ownerUserId)];
  }

  @override
  Future<void> saveActiveInstanceIdForUser(
    String instanceId,
    String? ownerUserId,
  ) async {
    _activeInstanceIdsByOwner[_ownerScope(ownerUserId)] = instanceId;
  }

  @override
  Future<void> clearActiveInstanceId() async {
    return clearActiveInstanceIdForUser(null);
  }

  @override
  Future<void> clearActiveInstanceIdForUser(String? ownerUserId) async {
    _activeInstanceIdsByOwner.remove(_ownerScope(ownerUserId));
  }

  @override
  Future<AppLocale> fetchAppLocale() async => _appLocale;

  @override
  Future<void> saveAppLocale(AppLocale locale) async {
    _appLocale = locale;
  }

  @override
  Future<OneRepMaxFormula> fetchAnalyticsFormula() async => _analyticsFormula;

  @override
  Future<void> saveAnalyticsFormula(OneRepMaxFormula formula) async {
    _analyticsFormula = formula;
  }

  @override
  Future<double> fetchGlassOpacity() async => _glassOpacity;

  @override
  Future<void> saveGlassOpacity(double opacity) async {
    _glassOpacity = opacity;
  }

  @override
  Future<double> fetchKgBarWeight() async => _kgBarWeight;

  @override
  Future<void> saveKgBarWeight(double value) async {
    _kgBarWeight = value;
  }

  @override
  Future<double> fetchLbBarWeight() async => _lbBarWeight;

  @override
  Future<void> saveLbBarWeight(double value) async {
    _lbBarWeight = value;
  }

  @override
  Future<String?> fetchHomeDisplayName({String? ownerUserId}) async =>
      _homeDisplayName;

  @override
  Future<void> saveHomeDisplayName(String value, {String? ownerUserId}) async {
    final trimmed = value.trim();
    _homeDisplayName = trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<void> clearHomeDisplayName({String? ownerUserId}) async {
    _homeDisplayName = null;
  }

  @override
  Future<DateTime?> fetchHomeMilestonesLastSeenAt({
    String? ownerUserId,
  }) async => _homeMilestonesLastSeenAt;

  @override
  Future<void> saveHomeMilestonesLastSeenAt(
    DateTime value, {
    String? ownerUserId,
  }) async {
    _homeMilestonesLastSeenAt = value;
  }

  @override
  Future<WorkoutSessionState?> fetchActiveSessionDraft(
    String instanceId, {
    String? ownerUserId,
  }) async {
    return _sessionDrafts[instanceId];
  }

  @override
  Future<void> saveActiveSessionDraft(
    WorkoutSessionState draft, {
    String? ownerUserId,
  }) async {
    _sessionDrafts[draft.instanceId] = WorkoutSessionState.fromJson(
      jsonDecode(jsonEncode(draft.toJson())) as Map<String, dynamic>,
    );
  }

  @override
  Future<void> clearActiveSessionDraft(
    String instanceId, {
    String? ownerUserId,
  }) async {
    _sessionDrafts.remove(instanceId);
  }

  @override
  Future<String> fetchOrCreateDeviceId() async {
    _deviceId ??= 'test-device-id';
    return _deviceId!;
  }

  @override
  Future<void> claimLocalDataForUser(String ownerUserId) async {
    final updatedTemplates = <String, StoredTemplateRecord>{};
    for (final entry in _templates.entries) {
      final record = entry.value;
      updatedTemplates[entry.key] = StoredTemplateRecord(
        template: record.template,
        isBuiltIn: record.isBuiltIn,
        sourceTemplateId: record.sourceTemplateId,
        createdAt: record.createdAt,
        lastModifiedAt: record.lastModifiedAt,
        instanceCount: record.instanceCount,
        ownerUserId: record.isBuiltIn
            ? null
            : (record.ownerUserId ?? ownerUserId),
        deletedAt: record.deletedAt,
        version: record.version,
        syncStatus: record.isBuiltIn ? record.syncStatus : 'pending_upload',
        lastSyncedAt: record.lastSyncedAt,
        lastModifiedByDeviceId: record.lastModifiedByDeviceId,
      );
    }
    _templates
      ..clear()
      ..addAll(updatedTemplates);

    final updatedInstances = <String, StoredTrainingInstance>{};
    for (final entry in _instances.entries) {
      updatedInstances[entry.key] = entry.value.copyWith(
        ownerUserId: entry.value.ownerUserId ?? ownerUserId,
        syncStatus: 'pending_upload',
      );
    }
    _instances
      ..clear()
      ..addAll(updatedInstances);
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
    return _instances[activeInstanceId];
  }

  @override
  Future<StoredTrainingInstance?> fetchInstanceForTemplate(
    String templateId, {
    String? ownerUserId,
  }) async {
    final matches =
        _instances.values
            .where(
              (instance) =>
                  instance.templateId == templateId &&
                  instance.ownerUserId == ownerUserId,
            )
            .toList()
          ..sort((a, b) => a.instanceId.compareTo(b.instanceId));
    return matches.isEmpty ? null : matches.first;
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
    final instanceId = templateId == JackedAndTanSeed.templateId
        ? JackedAndTanSeed.instanceId
        : templateId == TsaIntermediateSeed.templateId
        ? TsaIntermediateSeed.instanceId
        : templateId == GzclpSeed.templateId
        ? GzclpSeed.instanceId
        : 'instance-$templateId';
    final instance = StoredTrainingInstance(
      instanceId: instanceId,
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
    final current = _instances[expectedInstance.instanceId];
    if (current == null || current.ownerUserId != ownerUserId) {
      throw StateError('The active training instance is no longer available.');
    }
    WorkoutLog? existingLog;
    for (final log in _workoutLogs) {
      if (log.logId == logRecord.logId) {
        existingLog = log;
        break;
      }
    }
    if (existingLog != null) {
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

    final previousLogs = [..._workoutLogs];
    try {
      if (existingLog == null) {
        await logWorkout(
          logRecord,
          ownerUserId: ownerUserId,
          syncStatus: syncStatus,
        );
      }
      await saveInstance(
        postInstance.copyWith(version: expectedInstance.version + 1),
        syncStatus: syncStatus,
      );
      return true;
    } catch (_) {
      _workoutLogs
        ..clear()
        ..addAll(previousLogs);
      _instances[expectedInstance.instanceId] = current;
      rethrow;
    }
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
    final existingIndex = _workoutLogs.indexWhere(
      (log) => log.logId == resolvedLog.logId,
    );
    if (existingIndex == -1) {
      _workoutLogs.add(resolvedLog);
    } else {
      _workoutLogs[existingIndex] = resolvedLog;
    }
  }

  @override
  Future<bool> workoutLogIdReserved(String id) async =>
      _workoutLogs.any((l) => l.logId == id);

  @override
  Future<WorkoutLog?> fetchWorkoutLogById(
    String logId, {
    String? ownerUserId,
  }) async {
    for (final log in _workoutLogs) {
      if (log.logId == logId) {
        return log;
      }
    }
    return null;
  }

  @override
  Future<void> updateWorkoutLog(
    WorkoutLog logRecord, {
    String? ownerUserId,
    String? syncStatus,
    String? deviceId,
  }) async {
    final index = _workoutLogs.indexWhere(
      (log) => log.logId == logRecord.logId,
    );
    if (index == -1) {
      throw StateError('Workout log not found: ${logRecord.logId}');
    }
    _workoutLogs[index] = logRecord;
  }

  @override
  Future<void> deleteWorkoutLog(String logId, {String? ownerUserId}) async {
    _workoutLogs.removeWhere((log) => log.logId == logId);
  }

  @override
  Future<List<WorkoutLog>> fetchWorkoutLogs(
    String instanceId, {
    String? ownerUserId,
  }) async {
    final logs =
        _workoutLogs.where((log) => log.instanceId == instanceId).toList()
          ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return logs;
  }

  @override
  Future<List<WorkoutLog>> fetchAllWorkoutLogs({String? ownerUserId}) async {
    final logs = [..._workoutLogs]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return logs;
  }

  @override
  Future<UserContentDocument> saveUserContent(
    UserContentDocument document, {
    int? expectedVersion,
    String? syncStatus,
    String? deviceId,
  }) async {
    UserContentValidation.validateDocument(document);
    final key = _userContentKey(document.kind, document.id);
    final existing = _userContent[key];
    if (expectedVersion != null &&
        (existing?.version ?? 0) != expectedVersion) {
      throw StateError('User content changed before it could be saved.');
    }
    if (existing != null &&
        document.ownerUserId != null &&
        existing.ownerUserId != null &&
        document.ownerUserId != existing.ownerUserId) {
      throw StateError('User content identity is already in use.');
    }
    final owner = document.ownerUserId ?? existing?.ownerUserId;
    final saved = UserContentDocument(
      id: document.id,
      kind: document.kind,
      payload: document.payload,
      ownerUserId: owner,
      createdAt: existing?.createdAt ?? document.createdAt,
      updatedAt: DateTime.now(),
      deletedAt: document.deletedAt,
      version: (existing?.version ?? 0) + 1,
      syncStatus:
          syncStatus ??
          (owner == null
              ? SyncStatusKeys.localOnly
              : SyncStatusKeys.pendingUpload),
      lastSyncedAt: document.lastSyncedAt ?? existing?.lastSyncedAt,
      lastModifiedByDeviceId:
          deviceId ??
          document.lastModifiedByDeviceId ??
          existing?.lastModifiedByDeviceId,
    );
    _userContent[key] = saved;
    return saved;
  }

  @override
  Future<List<UserContentDocument>> saveUserContentsAtomically(
    List<UserContentDocument> documents, {
    Map<String, int?> expectedVersions = const {},
    String? deviceId,
  }) async {
    final before = Map<String, UserContentDocument>.from(_userContent);
    try {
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
    } on Object {
      _userContent
        ..clear()
        ..addAll(before);
      rethrow;
    }
  }

  @override
  Future<UserContentDocument> saveRemoteUserContent(
    UserContentDocument document,
  ) async {
    UserContentValidation.validateDocument(document);
    _userContent[_userContentKey(document.kind, document.id)] = document;
    return document;
  }

  @override
  Future<UserContentDocument?> fetchUserContent(
    String id, {
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    for (final document in _userContent.values) {
      if (document.id == id &&
          document.ownerUserId == ownerUserId &&
          (includeDeleted || !document.isDeleted)) {
        return document;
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
    final document = _userContent[_userContentKey(kind, id)];
    if (document == null ||
        document.ownerUserId != ownerUserId ||
        (!includeDeleted && document.isDeleted)) {
      return null;
    }
    return document;
  }

  @override
  Future<List<UserContentDocument>> fetchUserContents(
    UserContentKind kind, {
    String? ownerUserId,
    bool includeDeleted = false,
  }) async {
    final documents =
        _userContent.values
            .where(
              (document) =>
                  document.kind == kind &&
                  document.ownerUserId == ownerUserId &&
                  (includeDeleted || !document.isDeleted),
            )
            .toList()
          ..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    return documents;
  }

  @override
  Future<void> deleteUserContent(
    String id, {
    required UserContentKind kind,
    String? ownerUserId,
    int? expectedVersion,
  }) async {
    final key = _userContentKey(kind, id);
    final existing = _userContent[key];
    if (existing == null ||
        existing.isDeleted ||
        existing.ownerUserId != ownerUserId) {
      throw StateError('User content is not available.');
    }
    if (expectedVersion != null && existing.version != expectedVersion) {
      throw StateError('User content changed before it could be deleted.');
    }
    _userContent[key] = UserContentDocument(
      id: existing.id,
      kind: existing.kind,
      payload: existing.payload,
      ownerUserId: existing.ownerUserId,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      version: existing.version + 1,
      syncStatus: ownerUserId == null
          ? SyncStatusKeys.localOnly
          : SyncStatusKeys.pendingDelete,
      lastSyncedAt: existing.lastSyncedAt,
      lastModifiedByDeviceId: existing.lastModifiedByDeviceId,
    );
  }
}
