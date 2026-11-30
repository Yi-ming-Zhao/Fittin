import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fittin_v2/src/application/active_session_provider.dart';
import 'package:fittin_v2/src/application/app_locale_provider.dart';
import 'package:fittin_v2/src/application/fittin_theme_provider.dart';
import 'package:fittin_v2/src/application/exercise_library_provider.dart';
import 'package:fittin_v2/src/domain/exercise_library.dart';
import 'package:fittin_v2/src/presentation/screens/free_training_screen.dart';
import '../support/in_memory_database_repository.dart';
import '../support/fake_today_workout_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ExerciseLibrary library;
  setUpAll(() async => library = await ExerciseLibraryLoader().load());
  testWidgets('an existing free draft offers resume and confirmed discard', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = InMemoryDatabaseRepository();
    await db.saveActiveSessionDraft(
      fakeWorkoutSessionState.copyWith(instanceId: 'free:local'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseRepositoryProvider.overrideWithValue(db),
          fittinThemePreferencesProvider.overrideWithValue(prefs),
          exerciseLibraryProvider.overrideWith((ref) async => library),
        ],
        child: const MaterialApp(home: FreeTrainingScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Resume free training'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('free-training-add-exercise')),
      findsNothing,
    );
    await tester.tap(find.text('Discard unfinished free training'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await db.fetchActiveSessionDraft('free:local'), isNotNull);
    await tester.tap(find.text('Discard unfinished free training'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await db.fetchActiveSessionDraft('free:local'), isNull);
    expect(
      find.byKey(const ValueKey('free-training-add-exercise')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('free-training-start')), findsNothing);
  });
  for (final size in const [
    Size(320, 568),
    Size(390, 568),
    Size(390, 844),
    Size(390, 926),
    Size(1200, 900),
  ]) {
    for (final locale in [AppLocale.en, AppLocale.zh]) {
      testWidgets('FreeTrainingScreen ${size.width}x${size.height} $locale', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final database = InMemoryDatabaseRepository();
        await database.saveAppLocale(locale);
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseRepositoryProvider.overrideWithValue(database),
              fittinThemePreferencesProvider.overrideWithValue(preferences),
              exerciseLibraryProvider.overrideWith((ref) async => library),
            ],
            child: const MaterialApp(home: FreeTrainingScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final add = find.byKey(const ValueKey('free-training-add-exercise'));
        expect(find.byKey(const ValueKey('free-training-start')), findsNothing);
        await tester.scrollUntilVisible(
          add,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(add).height, greaterThanOrEqualTo(44));
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(
          find.text(locale == AppLocale.zh ? '新增动作' : 'Add Exercise'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('exercise-catalog-sheet-frame')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
