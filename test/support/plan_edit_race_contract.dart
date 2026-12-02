import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/data/sync/sync_models.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';

Future<void> verifyPlanEditRace(
  DatabaseRepository a,
  DatabaseRepository b,
) async {
  const owner = 'same-owner', id = 'exercise-race';
  const initial = PlanTemplate(
    id: id,
    name: 'Base',
    description: '',
    phases: [
      Phase(
        id: 'p',
        name: 'One',
        workouts: [Workout(id: 'day', name: 'Day', exercises: [])],
      ),
    ],
  );
  await a.saveTemplate(
    initial,
    ownerUserId: owner,
    syncStatus: SyncStatusKeys.synced,
  );
  final base = (await a.fetchStoredTemplate(id, ownerUserId: owner))!;
  Future<String> edit(DatabaseRepository store, String name) async {
    try {
      await store.saveEditedTemplate(
        originalTemplateId: id,
        ownerUserId: owner,
        editingBase: base,
        draft: initial.copyWith(name: name),
      );
      return 'saved';
    } on PlanEditConflict {
      return 'conflict';
    }
  }

  final results = await Future.wait([edit(a, 'A'), edit(b, 'B')]);
  expect(results, unorderedEquals(['saved', 'conflict']));
  final newer = (await a.fetchStoredTemplate(id, ownerUserId: owner))!;
  await a.saveTemplate(
    newer.template,
    ownerUserId: owner,
    syncStatus: SyncStatusKeys.conflict,
  );
  final local = (await b.fetchStoredTemplate(id, ownerUserId: owner))!;
  final remote = initial.copyWith(name: 'Cloud');
  final row = {
    'id': id,
    'user_id': owner,
    'name': 'Cloud',
    'description': '',
    'raw_json': jsonEncode(remote.toJson()),
    'version': 2,
    'updated_at': DateTime.utc(2026).toIso8601String(),
  };
  await expectLater(
    a.trainingTransaction(() => a.installReviewedPlan(base, row)),
    throwsStateError,
  );
  expect((await a.fetchTemplate(id))!.name, local.template.name);
  await a.trainingTransaction(() async {
    await a.installReviewedPlan(local, row);
    await a.saveEditedTemplate(draft: local.template, ownerUserId: owner);
  });
  final plans = await b.fetchTemplates(ownerUserId: owner);
  expect(
    plans.where((p) => !p.isBuiltIn).map((p) => p.template.name),
    unorderedEquals(['Cloud', local.template.name]),
  );
  expect(
    (await b.fetchStoredTemplate(id, ownerUserId: owner))!.syncStatus,
    SyncStatusKeys.synced,
  );
}
