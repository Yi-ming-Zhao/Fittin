// What Today, a plan's page and History must show, one by one, on the real core: the rows of
// PARITY.md that no longer test walks through.
@TestOn('vm')
library;

import 'package:fittin/app/format.dart';
import 'package:fittin/app/ids.dart';
import 'package:fittin/app/strings.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/history/history_screen.dart';
import 'package:fittin/features/history/history_strings.dart';
import 'package:fittin/features/plans/plan_day_screen.dart';
import 'package:fittin/features/plans/plan_words.dart';
import 'package:fittin/features/plans/plans_screen.dart';
import 'package:fittin/features/plans/plans_strings.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:fittin/features/today/today_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const gzclp = 'gzclp-4day-12week';

void main() {
  setUpAll(loadFonts);

  test('the date over the greeting, in both languages', () {
    final day = DateTime(2026, 12, 21);
    expect(longDateText(const Strings('en'), day), 'Monday, 21 December');
    expect(longDateText(const Strings('zh'), day), '12月21日 周一');
  });

  testWidgets('the next session: its plan, place, exercises, and why a weight', (tester) async {
    final app = await Harness.start(tester);
    final home = await app.startProgram();
    final w = TodayStrings(app.state.s);
    final run = home.run!;
    final day = (await tester.runAsync(() => app.core.day(run.nextDay!)))!;
    expect(find.text(longDateText(app.state.s, DateTime.now())), findsOneWidget);
    expect(find.text(run.days.first.name), findsWidgets, reason: screenText());
    expect(find.text(run.program), findsWidgets);
    expect(find.textContaining(w.week(1)), findsWidgets);
    expect(find.textContaining(w.about(day.minutes)), findsOneWidget);
    expect(find.textContaining(w.exercises(day.slots.length)), findsOneWidget);
    for (final slot in day.slots.take(3)) {
      expect(find.text(slot.exercise.name), findsWidgets, reason: slot.exercise.name);
    }
    expect(find.text('3 × 5+'), findsWidgets, reason: screenText());
    // On a phone of a common size Start is there without scrolling.
    final start = tester.getRect(find.byKey(const Key('start-day')));
    expect(start.bottom, lessThan(tester.getRect(find.byKey(const Key('tab-today'))).top));

    await app.tap(find.byKey(const Key('why-link')).first);
    final target = day.slots.first.sets.firstWhere((set) => set.role is RoleWork).target;
    expect(
      find.text(app.t('whyTitle', {'w': weightText((target as TargetLoad).value.weight)})),
      findsOneWidget,
      reason: screenText(),
    );
  });

  testWidgets('Start tapped twice opens one workout, and Today goes on with it', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await tester.tap(find.byKey(const Key('start-day')));
    await tester.tap(find.byKey(const Key('start-day')), warnIfMissed: false);
    await app.settle();
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
    expect((await tester.runAsync(app.core.home))!.open, hasLength(1));
    await app.tap(find.byTooltip(app.t('back')).last);
    await app.tap(find.byKey(const Key('continue-workout')));
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
    expect((await tester.runAsync(app.core.home))!.open, hasLength(1));
  });

  testWidgets('without a plan: plans, free training and cardio are offered', (tester) async {
    final app = await Harness.start(tester);
    final w = TodayStrings(app.state.s);
    expect(find.byKey(const Key('browse-plans')), findsOneWidget);
    expect(find.text(w.freeTraining), findsOneWidget);
    await app.tap(find.text(w.cardio));
    expect(app.state.tab, 'body');
    await app.openTab('today');
    await app.tap(find.byKey(const Key('browse-plans')));
    expect(find.byType(PlansScreen), findsOneWidget);
    // With one they are the two tiles below.
    await app.startProgram();
    await app.openTab('today');
    await app.show(find.byKey(const Key('record-cardio')));
    expect(find.byKey(const Key('free-training')), findsOneWidget);
    await app.tap(find.byKey(const Key('record-cardio')));
    expect(app.state.tab, 'body');
  });

  testWidgets('Today has the last three workouts; a tap opens the record', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    for (var i = 0; i < 4; i++) {
      await app.finishDay();
    }
    final recent = app.state.home!.recent;
    expect(recent, hasLength(3));
    for (final card in recent) {
      await app.show(find.byKey(Key('recent-${card.id}')));
      expect(find.byKey(Key('recent-${card.id}')), findsOneWidget);
    }
    // The row has the best sets, how long it took and how much it was.
    final row = find.byKey(Key('recent-${recent.first.id}'));
    expect(
      find.descendant(of: row, matching: find.textContaining(recent.first.title)),
      findsWidgets,
      reason: screenText(),
    );
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining(volumeText(recent.first.totals.volume), findRichText: true),
      ),
      findsWidgets,
      reason: screenText(),
    );
    await app.tap(row);
    expect(find.byType(SummaryScreen), findsOneWidget);
    await app.tap(find.byTooltip(app.t('back')).last);
    await app.tap(find.text(TodayStrings(app.state.s).history));
    expect(find.byType(HistoryScreen), findsOneWidget);
  });

  testWidgets('History goes on while it is scrolled', (tester) async {
    final app = await Harness.start(tester);
    await tester.runAsync(() async {
      for (var i = 0; i < pageSize + 5; i++) {
        final workout = await app.core.startWorkout(id: newId(), day: null);
        await app.core.command(workout: workout.id, id: newId(), changes: const [ChangeFinish()]);
      }
      await app.state.refreshHome();
    });
    await app.settle();
    await app.openHistory();
    final all = (await tester.runAsync(() => app.core.history(limit: 100)))!;
    final done = all.length;
    expect(done, greaterThan(pageSize), reason: 'more than one page');
    final oldest = find.byKey(Key('workout-${all.last.id}'), skipOffstage: false);
    expect(oldest, findsNothing);
    for (var i = 0; i < 30 && oldest.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
      // The next page comes from the core.
      await app.settle();
    }
    expect(oldest, findsOneWidget, reason: 'the oldest');
  });

  testWidgets('a history without workouts, and one put away with its days left', (tester) async {
    final app = await Harness.start(tester);
    final w = HistoryStrings(app.state.s);
    app.state.navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
    );
    await app.settle();
    expect(find.text(w.emptyTitle), findsOneWidget, reason: screenText());
    app.state.navigator.currentState!.pop();
    await app.settle();
    await app.startProgram();
    final done = await app.finishDay();
    await tester.runAsync(() async {
      await app.core.command(workout: done.id, id: newId(), changes: const [ChangeDiscard()]);
      await app.state.refreshHome();
    });
    await app.settle();
    await app.openPutAway();
    expect(find.text(w.daysLeft(30)), findsOneWidget, reason: screenText());
    await app.tapText(app.t('restore'));
    expect((await tester.runAsync(app.core.history))!, hasLength(1));
  });

  testWidgets('the page of a plan and of one of its days, in English and Chinese', (tester) async {
    for (final language in ['en', 'zh']) {
      final app = await Harness.start(tester, language: language);
      final s = app.state.s;
      final view = (await tester.runAsync(() => app.core.program(gzclp)))!;
      await app.openTab('plans');
      // The card in the library: what kind it is, its name, and three numbers.
      await app.show(find.byKey(const Key('plan-$gzclp')));
      final card = find.byKey(const Key('plan-$gzclp'));
      for (final text in [s.ps('builtin'), view.program.name, '${view.program.weeks}']) {
        expect(
          find.descendant(of: card, matching: find.textContaining(text, findRichText: true)),
          findsWidgets,
          reason: '$text in ${screenText()}',
        );
      }
      await app.tap(card);
      expect(find.text(view.program.name), findsWidgets);
      for (final key in ['plan-start', 'plan-edit', 'plan-share']) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
      }
      final day = view.blocks.first.weeks.first.days.first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('plan-day-1')),
        200,
        scrollable: find
            .descendant(of: find.byKey(const Key('plan-detail')), matching: find.byType(Scrollable))
            .first,
      );
      await app.tap(find.byKey(const Key('plan-day-1')));
      expect(find.byType(PlanDayScreen), findsOneWidget);
      expect(find.text(day.name), findsWidgets);
      expect(find.textContaining(s.pn('exCount', day.slots.length)), findsWidgets);
      final slot = day.slots.first;
      expect(find.text(slot.exercise.name), findsWidgets, reason: screenText());
      expect(find.textContaining(s.ps('rest', {'t': clock(slot.restSeconds!)})), findsWidgets);
      expect(find.text('× 5+', findRichText: true), findsWidgets, reason: screenText());
      expect(
        find.textContaining(loadText(s, view, slot, slot.groups.last)),
        findsWidgets,
        reason: screenText(),
      );
      expect(find.text(s.ps('work')), findsWidgets);
      if (language == 'zh') {
        expect(view.program.name, isNot(contains('Week')), reason: 'plans are named in Chinese');
        expect(day.name, matches(RegExp('[一-鿿]')));
      }
      await tester.pumpWidget(const SizedBox());
    }
  });
}
