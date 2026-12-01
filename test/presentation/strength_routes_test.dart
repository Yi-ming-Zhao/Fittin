import 'package:flutter/material.dart';
import 'dart:io';
import 'package:fittin_v2/src/application/exercise_library_provider.dart';
import 'package:fittin_v2/src/domain/exercise_library.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import 'package:fittin_v2/src/data/database_repository.dart';
import 'package:fittin_v2/src/domain/models/training_plan.dart';
import 'package:fittin_v2/src/presentation/screens/annual_schedule_screen.dart';
import 'package:fittin_v2/src/presentation/screens/personal_review_screen.dart';
import 'package:fittin_v2/src/presentation/widgets/history_table_import.dart';
import '../support/in_memory_database_repository.dart';

void main() {
  testWidgets(
    'unknown annual calendar remains read-only and is never overwritten',
    (tester) async {
      final repo = InMemoryDatabaseRepository();
      final instance = StoredTrainingInstance(
        instanceId: 'f',
        templateId: 'p',
        currentWorkoutIndex: 0,
        states: [],
        engineState: {
          'personalAnnualCalendar': {'v': 99},
        },
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: AnnualScheduleScreen(
              instance,
              const PlanTemplate(
                id: 'p',
                name: 'Plan',
                description: '',
                phases: [],
              ),
              false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('stored data was preserved'), findsOneWidget);
      expect(instance.engineState['personalAnnualCalendar'], {'v': 99});
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );
  for (final size in [
    const Size(320, 568),
    const Size(390, 568),
    const Size(390, 844),
    const Size(390, 926),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'annual schedule and personal review at ${size.width}x${size.height}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = InMemoryDatabaseRepository();
        final instance = StoredTrainingInstance(
          instanceId: 'i',
          templateId: 'p',
          currentWorkoutIndex: 0,
          states: [],
        );
        const plan = PlanTemplate(
          id: 'p',
          name: 'Plan',
          description: '',
          phases: [],
        );
        for (final screen in <Widget>[
          AnnualScheduleScreen(instance, plan, true),
          const PersonalReviewScreen(),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
              child: MaterialApp(
                builder: (c, w) => MediaQuery(
                  data: MediaQuery.of(c).copyWith(
                    textScaler: TextScaler.linear(size.width == 320 ? 1.6 : 1),
                  ),
                  child: w!,
                ),
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(screen.runtimeType), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
  testWidgets(
    'paste historical sets, preview, import and reconcile the same data without adding again',
    (tester) async {
      final repo = InMemoryDatabaseRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseRepositoryProvider.overrideWithValue(repo),
            exerciseLibraryProvider.overrideWith(
              (ref) async => ExerciseLibrary.fromJsonString(
                File(exerciseLibraryAssetPath).readAsStringSync(),
              ),
            ),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (c) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.push(
                    c,
                    MaterialPageRoute(
                      builder: (_) => const HistoryTableImport(true),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      for (var round = 0; round < 2; round++) {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('从 Excel 或 Sheets 粘贴'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField),
          'date,exercise,kg,reps\n2015-01-02,Squat,100,5',
        );
        await tester.tap(find.text('加入对账'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('预览与对账'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(round == 0 ? '新增 1 堂' : '相同 1 堂'),
          findsOneWidget,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((t) => t.data)
              .join(' · '),
        );
        if (round == 0) {
          await tester.tap(find.text('仅导入新增训练'));
          await tester.pumpAndSettle();
        }
      }
      expect((await repo.fetchAllWorkoutLogs()).length, 1);
    },
  );
}
