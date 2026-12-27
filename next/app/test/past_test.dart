// A workout of the past as a whole: deleting it with or without giving its day back to the
// program, and moving it to when it really was.
@TestOn('vm')
library;

import 'package:fittin/app/format.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/history/history_screen.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  /// A program with its first day done, and the record of that day open.
  Future<WorkoutView> record() async {
    await startProgram();
    final done = await finishDay();
    await openHistory();
    await tap(find.byKey(Key('workout-${done.id}')));
    expect(find.byType(SummaryScreen), findsOneWidget);
    return done;
  }

  Future<void> choose(String line) async {
    await tap(find.byTooltip(t('menu')));
    await tapText(state.s.su(line));
  }

  Future<int?> nextDay() async => (await tester.runAsync(core.home))!.run!.nextDay;
}

void main() {
  setUpAll(loadFonts);

  testWidgets('deleted and trained again, the day is open again', (tester) async {
    final app = await Harness.start(tester);
    await app.record();
    expect(await app.nextDay(), 1);
    await app.choose('putAway');
    expect(find.byKey(const Key('delete-only')), findsOneWidget, reason: screenText());
    await app.tap(find.byKey(const Key('delete-release')));
    expect(find.byType(SummaryScreen), findsNothing);
    expect(find.byType(HistoryScreen), findsOneWidget);
    expect(await app.nextDay(), 0);
    expect(await tester.runAsync(app.core.history), isEmpty);
    expect(await tester.runAsync(app.core.discarded), hasLength(1));
  });

  testWidgets('deleted only, the program stays where it is', (tester) async {
    final app = await Harness.start(tester);
    await app.record();
    await app.choose('putAway');
    await app.tap(find.byKey(const Key('delete-only')));
    expect(await app.nextDay(), 1);
    expect(await tester.runAsync(app.core.history), isEmpty);
  });

  testWidgets('a workout is moved to another day and keeps its length', (tester) async {
    final app = await Harness.start(tester);
    final done = await app.record();
    await app.choose('when');
    final save = find.byKey(const Key('when-save'));
    expect(tester.widget<PrimaryButton>(save).onPressed, isNull, reason: 'nothing to move yet');
    // Back a month, to its 3rd, an hour later in the day than it was.
    await app.tap(find.byKey(const Key('month-before')));
    final start = at(done.startedAt);
    final month = DateTime(start.year, start.month - 1);
    await app.tap(find.byKey(Key('when-${month.year}-${month.month}-3')));
    await app.tap(
      find.descendant(
        of: find.byKey(const Key('when-hour')),
        matching: find.byTooltip(app.state.s.su('hourMore')),
      ),
    );
    await app.tap(save);
    final moved = (await tester.runAsync(() => app.core.workout(done.id)))!;
    expect(
      at(moved.startedAt),
      DateTime(month.year, month.month, 3, (start.hour + 1) % 24, start.minute),
    );
    expect(moved.totals.duration, done.totals.duration);
    expect(find.text(dateText(app.state.s, moved.startedAt)), findsWidgets, reason: screenText());
  });

  for (final language in ['en', 'zh']) {
    testWidgets('both sheets fit 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      await app.record();
      await app.choose('putAway');
      expect(find.byKey(const Key('delete-release')), findsOneWidget);
      app.state.navigator.currentState!.pop();
      await app.settle();
      await app.choose('when');
      await app.show(find.byKey(const Key('when-save')));
      expect(find.byKey(const Key('when-save')), findsOneWidget);
    });
  }
}
