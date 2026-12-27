// What is done with a plan, on the real core: first weights that can be changed, stopping
// and going on, copying, renaming, deleting, sharing and importing, and the days of a week.
@TestOn('vm')
library;

import 'package:fittin/app/format.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/plans/plan_start.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:fittin/features/plans/plans_strings.dart';
import 'package:fittin/features/session/session_screen.dart';
import 'package:fittin/features/today/today_strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const gzclp = 'gzclp-4day-12week';

extension on Harness {
  String p(String key, [Map<String, Object?> values = const {}]) => state.s.ps(key, values);
  TodayStrings get w => TodayStrings(state.s);

  Future<void> tapKey(String key) async {
    final finder = find.byKey(Key(key));
    // A list builds what is far down only when it is scrolled there.
    await show(finder);
    await tap(finder.last);
  }

  Future<void> openPlan(String id) async {
    await openTab('plans');
    await tap(find.byKey(Key('plan-$id')));
  }

  /// Plan [id] with every max left out, as far as the review.
  Future<void> review(String id) async {
    await openPlan(id);
    await tester.tap(find.byKey(const Key('plan-start')));
    await settle();
    for (var i = 0; i < 20 && find.byType(StartReviewScreen).evaluate().isEmpty; i++) {
      await tester.tap(find.byKey(const Key('max-next')));
      await settle();
    }
    await settle(frames: const Duration(milliseconds: 800));
  }

  /// What the app put on the clipboard.
  List<String> clipboard() {
    final texts = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') {
        texts.add((call.arguments as Map)['text'] as String);
      }
      if (call.method == 'Clipboard.getData') return {'text': texts.lastOrNull ?? ''};
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return texts;
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('first weights come from the lifter’s own sets, and can be changed', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    for (var i = 0; i < 4; i++) {
      await app.finishDay();
    }
    // The rows and curls of the plan start with a weight the lifter chooses.
    app.state.showHome((await tester.runAsync(() => app.core.endRun(app.state.home!.run!.id)))!);
    await app.settle();
    final first = (await tester.runAsync(() => app.core.startReview(gzclp, const [], const [])))!;
    final suggested = first.firstWhere((one) => one.source is FirstWeightSourceSuggested);
    await app.review(gzclp);
    expect(find.textContaining(app.p('reviewSuggested')), findsOneWidget, reason: screenText());
    final row = find.ancestor(
      of: find.text(suggested.exercise.name),
      matching: find.byType(Pressable),
    );
    await app.tap(row.first);
    expect(find.byType(NumberPad), findsOneWidget, reason: screenText());
    await app.pad('42.5');
    expect(find.textContaining(app.p('srcOwn')), findsWidgets);
    await tester.tap(find.byKey(const Key('review-start')));
    await app.settle(frames: const Duration(milliseconds: 1000));
    // The run has the entered weight, and the suggested ones that were agreed to.
    final program = (await tester.runAsync(() => app.core.program(gzclp)))!;
    Weight? of(String track) => program.tracks.firstWhere((one) => one.id == track).weight;
    expect(of(suggested.track)?.value, 42.5);
    for (final one in first.where((one) => one.source is FirstWeightSourceSuggested).skip(1)) {
      expect(sameWeight(of(one.track)!, one.weight!), isTrue, reason: one.exercise.name);
    }
  });

  testWidgets('a five-rep max is worked out from a one-rep max', (tester) async {
    final app = await Harness.start(tester);
    await app.openPlan(gzclp);
    await tester.tap(find.byKey(const Key('plan-start')));
    await app.settle();
    await app.tap(
      find.descendant(of: find.byKey(const Key('max-kind')), matching: find.text('1RM')),
    );
    for (var i = 0; i < 4; i++) {
      for (final digit in ['1', '0', '0']) {
        await tester.tap(find.descendant(of: find.byType(NumberKeys), matching: find.text(digit)));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('max-next')));
      await app.settle();
    }
    await tester.tap(find.byKey(const Key('review-start')));
    await app.settle(frames: const Duration(milliseconds: 1000));
    final five = (await tester.runAsync(() => app.core.fiveRepMax(kg(100))))!;
    expect(five.value, lessThan(100));
    final maxes = app.state.home!.run!.maxes;
    expect({for (final max in maxes) max.max?.value}, {five.value});
  });

  testWidgets('a stopped plan goes on where it was', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    for (var i = 0; i < 5; i++) {
      await app.finishDay();
    }
    final run = app.state.home!.run!;
    expect(run.week, 1);
    await app.openPlan(gzclp);
    await app.tapKey('plan-manage');
    await app.tapKey('plan-stop');
    await app.tapText(app.p('stopYes'));
    expect(app.state.home!.run, isNull);
    await app.show(find.byKey(const Key('plan-stopped')));
    expect(find.text(app.p('stoppedIn', {'i': 2, 'n': 13})), findsOneWidget, reason: screenText());
    await app.tapKey('plan-resume');
    expect(app.state.home!.run!.id, run.id);
    expect((app.state.home!.run!.week, app.state.home!.run!.nextDay), (run.week, run.nextDay));
    expect(app.state.tab, 'today');
  });

  testWidgets('a plan is restarted from week 1 after a question', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    for (var i = 0; i < 5; i++) {
      await app.finishDay();
    }
    final before = app.state.home!.run!;
    await app.openPlan(gzclp);
    await app.tapKey('plan-manage');
    await app.tapKey('plan-restart');
    await app.tapText(app.p('restartYes'));
    // The maxes are there from last time.
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('max-next')));
      await app.settle();
    }
    await tester.tap(find.byKey(const Key('review-start')));
    await app.settle(frames: const Duration(milliseconds: 1000));
    final run = app.state.home!.run!;
    expect((run.week, run.nextDay), (0, 0));
    expect(run.id, isNot(before.id));
    expect({for (final max in run.maxes) max.max?.value}, isNot(contains(null)));
  });

  testWidgets('the plan is shared from Today', (tester) async {
    final app = await Harness.start(tester);
    expect(find.byKey(const Key('today-share')), findsNothing, reason: 'there is no plan');
    await app.startProgram();
    await app.openTab('today');
    await app.tapKey('today-share');
    expect(find.byKey(const Key('qr')), findsOneWidget, reason: screenText());
  });

  testWidgets('a copy is made, renamed and deleted; workouts stay', (tester) async {
    final app = await Harness.start(tester);
    await app.openPlan(gzclp);
    await app.tapKey('plan-more');
    expect(find.byKey(const Key('plan-delete')), findsNothing, reason: 'it comes with the app');
    await app.tapKey('plan-copy');
    Future<List<ProgramCard>> own() async => [
      ...(await tester.runAsync(app.core.programs))!.where((program) => !program.builtin),
    ];
    expect(await own(), hasLength(1));
    await app.tapKey('plan-more');
    await app.tapKey('plan-rename');
    await tester.enterText(find.byKey(const Key('plan-name')), '我的 GZCLP');
    await app.settle();
    await app.tapKey('plan-name-done');
    expect((await own()).single.name, '我的 GZCLP');
    expect(find.text('我的 GZCLP'), findsWidgets);
    await app.tapKey('plan-more');
    await app.tapKey('plan-delete');
    await app.tap(find.widgetWithText(Pressable, app.p('deletePlan')).last);
    expect(await own(), isEmpty);
  });

  testWidgets('a plan is shared as a code, and the code becomes a plan again', (tester) async {
    final app = await Harness.start(tester);
    final copied = app.clipboard();
    final id = (await tester.runAsync(
      () => app.core.copyProgram(gzclp, newId: 'user-program:mine'),
    ))!.id;
    await tester.runAsync(app.state.refreshHome);
    await app.openPlan(id);
    await tester.tap(find.byKey(const Key('plan-share')));
    await app.settle();
    await app.tapKey('share-copy');
    expect(copied.single, startsWith('fittin-plan:'));
    // The clipboard is where another phone would paste from.
    app.state.navigator.currentState!.popUntil((route) => route.isFirst);
    await app.settle(frames: const Duration(milliseconds: 800));
    await app.tapKey('plan-import');
    await app.tapKey('plan-paste');
    await app.tapKey('import-paste');
    expect(find.byKey(const Key('import-keep')), findsOneWidget, reason: screenText());
    await app.tapKey('import-keep');
    final own = (await tester.runAsync(app.core.programs))!.where((one) => !one.builtin);
    expect(own, hasLength(2));
  });

  testWidgets('a built-in plan is a QR code, and is opened, not copied', (tester) async {
    final app = await Harness.start(tester);
    await app.openPlan(gzclp);
    await tester.tap(find.byKey(const Key('plan-share')));
    await app.settle();
    expect(find.byKey(const Key('qr')), findsOneWidget, reason: screenText());
    app.state.navigator.currentState!.popUntil((route) => route.isFirst);
    await app.settle(frames: const Duration(milliseconds: 800));
    await app.tapKey('plan-import');
    await app.tapKey('plan-paste');
    await tester.enterText(find.byKey(const Key('import-code')), 'fittin-plan:@$gzclp');
    await app.settle();
    expect(find.text(app.p('openPlan')), findsOneWidget, reason: screenText());
    await app.tapKey('import-keep');
    expect(find.byKey(const Key('plan-detail')), findsOneWidget);
    expect((await tester.runAsync(app.core.programs))!.where((one) => !one.builtin), isEmpty);
  });

  testWidgets('what is no plan code says why', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    await app.tapKey('plan-import');
    await app.tapKey('plan-paste');
    for (final (text, problem) in [
      ('hello', 'codeNot'),
      // Cut off when it was copied.
      ('fittin-plan:H4sIAAAA', 'codeBroken'),
    ]) {
      await tester.enterText(find.byKey(const Key('import-code')), text);
      await app.settle();
      expect(find.text(app.p(problem)), findsOneWidget, reason: screenText());
      expect(find.byKey(const Key('import-keep')), findsNothing);
    }
  });

  testWidgets('a day is skipped, and a day that was given back is trained later', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.openTab('today');
    await app.tapKey('choose-day');
    await app.tapKey('skip-day');
    await app.tapText(app.w.skipYes);
    var run = app.state.home!.run!;
    expect(run.nextDay, 1, reason: 'the first day is left out');
    expect(app.state.home!.recent, isEmpty, reason: 'nothing is recorded');

    // The second day is done; its workout is deleted in the week after and waits.
    final done = await app.finishDay();
    for (var i = 0; i < 3; i++) {
      await app.finishDay();
    }
    await tester.runAsync(
      () => app.core.ask(RequestReleaseWorkout(workout: done.id, id: 'release')),
    );
    await tester.runAsync(app.state.refreshHome);
    await app.settle();
    run = app.state.home!.run!;
    expect(run.released, hasLength(1));
    await app.tapKey('choose-day');
    expect(find.text(app.w.fromWeek(1)), findsOneWidget, reason: screenText());
    await app.tapKey('released-start-0-1');
    expect(find.byType(SessionScreen), findsOneWidget);
  });

  for (final language in ['en', 'zh']) {
    testWidgets('fits 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      final id = (await tester.runAsync(
        () => app.core.copyProgram(gzclp, newId: 'user-program:mine'),
      ))!.id;
      await tester.runAsync(app.state.refreshHome);
      await app.openPlan(id);
      await tester.tap(find.byKey(const Key('plan-share')));
      await app.settle();
      expectTargets(tester, 'share');
      app.state.navigator.currentState!.pop();
      await app.settle();
      await app.tapKey('plan-more');
      expectTargets(tester, 'more');
      app.state.navigator.currentState!.popUntil((route) => route.isFirst);
      await app.settle(frames: const Duration(milliseconds: 800));
      await app.tapKey('plan-import');
      await app.tapKey('plan-paste');
      final code = (await tester.runAsync(() => app.core.shareProgram(id)))!;
      await tester.enterText(find.byKey(const Key('import-code')), code.text);
      await app.settle();
      expectTargets(tester, 'preview');
      app.state.navigator.currentState!.popUntil((route) => route.isFirst);
      await app.settle(frames: const Duration(milliseconds: 800));
      await app.startProgram();
      await app.openTab('today');
      await app.tapKey('choose-day');
      expectTargets(tester, 'days');
    });
  }
}
