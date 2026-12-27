// Training without a plan on the real core: picked, set, started, and the plan stays.
@TestOn('vm')
library;

import 'package:fittin/app/ids.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:fittin/features/plans/plans_strings.dart';
import 'package:fittin/features/session/session_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const bench = ExerciseName(id: 'bench_press', name: 'Bench Press');

extension on Harness {
  String p(String key, [Map<String, Object?> values = const {}]) => state.s.ps(key, values);

  Future<void> tapKey(String key) async {
    final finder = find.byKey(Key(key));
    // A list builds what is far down only when it is scrolled there.
    await show(finder);
    await tap(finder.last);
  }

  /// A finished workout with bench press, 3 × 8 at 60 kg.
  Future<void> benched() async {
    await tester.runAsync(() async {
      final id = newId();
      final view = await core.startFree(id, [
        FreeExercise(exercise: bench, sets: 3, reps: 8, weight: kg(60)),
      ]);
      await core.command(
        workout: id,
        id: newId(),
        changes: [
          for (final set in view.entries.single.sets)
            ChangeRecord(
              set: set.id,
              done: DoneSet(weight: kg(60), reps: 8),
            ),
          const ChangeFinish(),
        ],
      );
    });
    await tester.runAsync(state.refreshHome);
    await settle();
  }

  Future<void> pick(List<String> ids) async {
    for (final id in ids) {
      await tester.enterText(find.byKey(const Key('exercise-search')), id.replaceAll('_', ' '));
      await settle(frames: const Duration(seconds: 1));
      await settle();
      await tapKey('exercise-$id');
    }
    await tapKey('pick-done');
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('exercises come with the sets of last time, and the plan stays where it is', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.benched();
    final before = app.state.home!.run;
    await app.tapKey('free-training');
    expect(find.text(app.p('freeWhat')), findsOneWidget, reason: screenText());
    await app.pick(['bench_press', 'plank']);
    expect(find.textContaining('60 × 8'), findsWidgets, reason: screenText());
    expect(find.text('60 kg', findRichText: true), findsOneWidget);
    // One set more, five reps, 62.5 kg.
    await app.tapKey('free-sets-1');
    await app.pad('4');
    await app.tapKey('free-reps-1');
    await app.pad('5');
    await app.tapKey('free-weight-1');
    await app.pad('62.5');
    await app.tapKey('free-start');
    expect(find.byType(SessionScreen), findsOneWidget, reason: screenText());
    final home = (await tester.runAsync(app.core.home))!;
    final view = (await tester.runAsync(() => app.core.workout(home.open.single.id)))!;
    expect(view.title, '');
    expect([
      for (final set in view.entries.first.sets) (set.aimWeight?.value, set.aimReps),
    ], List.filled(4, (62.5, 5)));
    expect(view.entries.last.sets.first.planned?.reps, const RepsSeconds(seconds: 30));
    expect(home.run, before);

    // It is open: the same button goes on with it.
    app.state.navigator.currentState!.popUntil((route) => route.isFirst);
    await app.settle(frames: const Duration(milliseconds: 800));
    await app.tapKey('free-training');
    expect(find.byType(SessionScreen), findsOneWidget);
    expect((await tester.runAsync(app.core.home))!.open, hasLength(1));
  });

  testWidgets('left without a choice it says so, and can start empty', (tester) async {
    final app = await Harness.start(tester);
    await app.tapKey('free-training');
    app.state.navigator.currentState!.pop();
    await app.settle();
    expect(find.text(app.p('freeEmpty')), findsOneWidget, reason: screenText());
    await app.tapKey('free-blank');
    expect(find.byType(SessionScreen), findsOneWidget);
    expect((await tester.runAsync(app.core.home))!.open.single.lines, isEmpty);
  });

  testWidgets('an exercise is removed and comes back with undo; the list is kept', (tester) async {
    final app = await Harness.start(tester);
    await app.tapKey('free-training');
    await app.pick(['bench_press', 'squat']);
    await app.tap(find.byIcon(Icons.drag_indicator_rounded).first);
    await app.tapKey('free-remove');
    expect(find.byKey(const Key('free-card-2')), findsNothing);
    await app.tapText(app.t('undo'));
    expect(find.byKey(const Key('free-card-2')), findsOneWidget);
    await app.tapKey('header-back');
    await app.tapKey('free-training');
    expect(find.byKey(const Key('free-card-2')), findsOneWidget, reason: screenText());
  });

  for (final language in ['en', 'zh']) {
    testWidgets('fits 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      await app.benched();
      await app.tapKey('free-training');
      expectTargets(tester, 'picking');
      await app.tap(find.byKey(const Key('exercise-bench_press')).first);
      await app.tapKey('pick-done');
      expectTargets(tester, 'free training');
      await app.tapKey('free-weight-1');
      expectTargets(tester, 'weight');
      expect(find.byType(NumberPad), findsOneWidget);
    });
  }
}
