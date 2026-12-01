import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import 'package:fittin_v2/src/application/template_editor_provider.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/data/seeds/gzclp_seed.dart';
import 'package:fittin_v2/src/data/seeds/jacked_and_tan_seed.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';

import '../support/in_memory_database_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  InMemoryDatabaseRepository? repository;
  ProviderContainer? container;

  setUp(() async {
    repository = InMemoryDatabaseRepository();
    await repository!.ensureDefaultProgramSeeded();
    container = ProviderContainer(
      overrides: [databaseRepositoryProvider.overrideWithValue(repository!)],
    );
  });

  tearDown(() async {
    container?.dispose();
  });

  test(
    'full phase copies have independent identities; later-day edits never land in the first phase',
    () {
      final editor = container!.read(templateEditorProvider.notifier);
      editor.createBlankTemplate();
      PlanTemplate draft() => container!.read(templateEditorProvider).draft!;
      final original = draft().phases.first;
      editor.duplicatePhase(original.id);
      final duplicate = draft().phases.last;
      expect(duplicate.workouts.first.id, isNot(original.workouts.first.id));
      expect(
        duplicate.workouts.first.exercises.first.exerciseId,
        original.workouts.first.exercises.first.exerciseId,
      );
      editor.updateWorkoutName(1, 'Later phase');
      expect(draft().phases.first, original);
      expect(draft().phases.last.workouts.single.name, 'Later phase');
      editor.duplicateWorkout(1);
      expect(draft().phases.map((p) => p.workouts.length), [1, 2]);
      editor.removeWorkout(2);
      editor.travel(true);
      expect(draft().phases.map((p) => p.workouts.length), [1, 2]);
    },
  );

  test('new Chinese plans have localized names and sequential day labels', () {
    final localized = ProviderContainer(
      overrides: [
        databaseRepositoryProvider.overrideWithValue(repository!),
        appLocaleProvider.overrideWith(
          (ref) => AppLocaleNotifier(ref, initialLocale: AppLocale.zh),
        ),
      ],
    );
    addTearDown(localized.dispose);
    final editor = localized.read(templateEditorProvider.notifier);
    editor.createBlankTemplate();
    editor.addWorkout();
    final draft = localized.read(templateEditorProvider).draft!;
    expect(draft.name, '自定义计划');
    expect(draft.description, isEmpty);
    expect(draft.workouts.map((day) => day.dayLabel), ['D1', 'D2']);
    expect(draft.workouts.last.name, '训练日 2');
    expect(draft.workouts.last.exercises.single.name, '新动作');
    expect(draft.workouts.last.exercises.single.stages.single.name, '基础组');
    editor.removeWorkout(0);
    editor.addWorkout();
    expect(
      localized
          .read(templateEditorProvider)
          .draft!
          .workouts
          .map((day) => day.dayLabel),
      ['D2', 'D3'],
    );
  });

  test(
    'stale editor preserves both versions and can explicitly fork the local draft',
    () async {
      final editor = container!.read(templateEditorProvider.notifier);
      final original = (await repository!.fetchTemplate(
        GzclpSeed.templateId,
      ))!.copyWith(id: 'shared', name: 'Base');
      await repository!.saveTemplate(original);
      await editor.loadTemplate(original.id);
      editor.updateTemplateName('Offline draft');
      await repository!.saveTemplate(original.copyWith(name: 'Other device'));
      expect(await editor.saveTemplate(), isNull);
      final conflict = container!.read(templateEditorProvider);
      expect(conflict.conflict?.latest?.template.name, 'Other device');
      expect(conflict.draft?.name, 'Offline draft');
      final copy = await editor.saveTemplate(independentCopy: true);
      expect(copy!.template.id, isNot('shared'));
      expect(copy.template.name, 'Offline draft');
      expect((await repository!.fetchTemplate('shared'))!.name, 'Other device');
    },
  );

  test('editing the seeded template saves a customized copy', () async {
    final notifier = container!.read(templateEditorProvider.notifier);
    await notifier.loadTemplate(GzclpSeed.templateId);

    notifier.updateTemplateName('GZCLP Custom');
    notifier.updateSetTargetReps(0, 0, 0, 1, 12);
    notifier.updateSetType(0, 0, 0, 1, SetTypes.amrapSet);
    notifier.updateExerciseLoadUnit(0, 0, LoadUnits.lbs);
    notifier.updateScheduleMode(PlanScheduleModes.linear);

    final saved = await notifier.saveTemplate();
    final state = container!.read(templateEditorProvider);

    expect(saved, isNotNull);
    expect(saved!.template.id, isNot(GzclpSeed.templateId));
    expect(saved.template.name, 'GZCLP Custom');
    expect(
      saved
          .template
          .workouts
          .first
          .exercises
          .first
          .stages
          .first
          .sets[1]
          .targetReps,
      12,
    );
    expect(
      saved
          .template
          .workouts
          .first
          .exercises
          .first
          .stages
          .first
          .sets[1]
          .resolvedSetType,
      SetTypes.amrapSet,
    );
    expect(
      saved.template.workouts.first.exercises.first.loadUnit,
      LoadUnits.lbs,
    );
    expect(saved.template.resolvedScheduleMode, PlanScheduleModes.linear);
    expect(state.infoMessage, 'Saved as a new template copy.');
  });

  test(
    'loading a periodized built-in template normalizes editor metadata',
    () async {
      final notifier = container!.read(templateEditorProvider.notifier);
      await notifier.loadTemplate(JackedAndTanSeed.templateId);

      final state = container!.read(templateEditorProvider);
      final draft = state.draft!;

      expect(draft.resolvedScheduleMode, PlanScheduleModes.periodized);
      expect(
        draft.workouts.first.exercises.first.stages.first.sets.first.setType,
        isNotEmpty,
      );
    },
  );

  test('invalid drafts are blocked from saving', () async {
    final notifier = container!.read(templateEditorProvider.notifier);
    notifier.createBlankTemplate();
    notifier.updateTemplateName(' ');

    final saved = await notifier.saveTemplate();
    final state = container!.read(templateEditorProvider);

    expect(saved, isNull);
    expect(state.validationErrors, contains('Template name is required.'));
    expect(state.errorMessage, 'Template name is required.');
  });

  test(
    'editor persists equipment type, target rpe, and training max mapping',
    () async {
      final notifier = container!.read(templateEditorProvider.notifier);
      notifier.createBlankTemplate();

      notifier.updateExerciseEquipmentType(0, 0, EquipmentTypes.barbell);
      notifier.updateExerciseTrainingMaxLift(0, 0, 'bench');
      notifier.updateSetTargetRpe(0, 0, 0, 1, 7.5);

      final draft = container!.read(templateEditorProvider).draft!;
      final exercise = draft.workouts.first.exercises.first;

      expect(exercise.equipmentType, EquipmentTypes.barbell);
      expect(exercise.trainingMaxLift, 'bench');
      expect(exercise.stages.first.sets[1].targetRpe, 7.5);
    },
  );
}
