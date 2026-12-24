// The main way through the app, on the real core: start a program, start the day, record
// a set, undo, finish, see the summary, find it in History.
@TestOn('vm')
library;

import 'package:fittin/app/format.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/session/card_stack.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  testWidgets('a program from its start to what it does with the first day', (tester) async {
    final app = await Harness.start(tester);
    expect(find.text(app.t('chooseProgram')), findsOneWidget, reason: screenText());
    final programs = await tester.runAsync(app.core.programs);
    expect(programs, hasLength(5));
    final gzclp = programs!.firstWhere((program) => program.id.contains('gzclp'));

    await app.tapText(gzclp.name);
    expect(find.text(app.t('yourMaxes')), findsOneWidget, reason: screenText());
    final setup = await tester.runAsync(() => app.core.setup(gzclp.id));
    for (final max in setup!.maxes) {
      await app.tapText(liftName(max.name));
      await app.pad('100');
    }
    expect(find.text('100 kg'), findsNWidgets(setup.maxes.length));
    await app.tapText(app.t('startProgram'));

    // Today.
    expect(_title(app.t('today')), findsOneWidget, reason: screenText());
    expect(find.text(gzclp.name), findsWidgets);
    expect(find.byKey(const Key('start-day')), findsOneWidget);
    expect(find.textContaining('kg'), findsWidgets, reason: 'the day shows its weights');
    await app.tap(find.byKey(const Key('start-day')));

    // The session: record the first set as aimed.
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
    var workout = (await tester.runAsync(() => app.core.home()))!.open.single;
    await app.tap(find.byKey(const Key('done')));
    var view = (await tester.runAsync(() => app.core.workout(workout.id)))!;
    final first = view.entries.expand((entry) => entry.sets).first;
    expect(first.done, isNotNull, reason: 'Done records the current set');
    expect(first.done!.rpe, isNull, reason: 'a blank RPE stays blank');
    expect(find.byKey(const Key('rest')), findsOneWidget, reason: 'the rest starts');

    // Undo takes it back.
    await app.tap(find.byTooltip(app.t('undo')));
    view = (await tester.runAsync(() => app.core.workout(workout.id)))!;
    expect(view.entries.expand((entry) => entry.sets).first.done, isNull);
    expect(find.byKey(const Key('rest')), findsNothing, reason: 'the rest goes with the set');

    // Record the first work set (warm-ups have no RPE) with RPE 8, then finish.
    final sets = view.entries.first.sets;
    final work = sets.firstWhere((set) => set.role is RoleWork);
    for (var i = 0; i < sets.indexOf(work); i++) {
      await app.swipe(SwipeDirection.left);
    }
    await app.tap(find.text('8').last);
    await app.tap(find.byKey(const Key('done')));
    view = (await tester.runAsync(() => app.core.workout(workout.id)))!;
    expect(view.entries.first.sets.firstWhere((set) => set.id == work.id).done!.rpe, 8);
    await app.finish();

    // The summary says what the program does with it.
    expect(find.text(app.state.s.su('complete')), findsOneWidget, reason: screenText());
    expect(find.byKey(const Key('effects')), findsOneWidget);
    expect(find.textContaining('1 / ${view.totals.setsPlanned}', findRichText: true), findsWidgets);
    await app.tap(find.byKey(const Key('back-today')));

    // History has it.
    expect(_title(app.t('today')), findsOneWidget);
    await app.tapText(app.t('history'));
    final history = (await tester.runAsync(() => app.core.history()))!;
    expect(history, hasLength(1));
    expect(find.text(history.single.title), findsWidgets, reason: screenText());
    workout = history.single;
    expect(workout.status, const StatusFinished());
  });
}

/// The screen's title (the tab bar has a "Today" too).
Finder _title(String text) =>
    find.descendant(of: find.byType(ScreenHeader), matching: find.text(text));
