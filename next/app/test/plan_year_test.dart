// The plan of the year on the real core: phases on dates, what a change moves, what cannot be.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:fittin/features/plans/year_screen.dart';
import 'package:fittin/features/plans/year_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  String y(String key) => state.s.ys(key);

  Future<void> tapKey(String key) async {
    final finder = find.byKey(Key(key));
    await show(finder);
    await tap(finder.last);
  }

  Future<List<YearPhase>> phases() async => (await tester.runAsync(core.yearPlan))!.phases;

  Future<void> openPage() async {
    openYear(state.navigator.currentContext!);
    await settle();
  }

  Future<void> addRecovery() async {
    await tapKey('year-recovery');
    await tapKey('year-save');
  }
}

DateTime day(Date date) => DateTime(date.year, date.month, date.day);

void main() {
  setUpAll(loadFonts);

  testWidgets('phases follow each other, move together, and leave the plan alone', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    final run = app.state.home!.run!;
    await app.openTab('plans');
    await app.tap(find.byKey(Key('plan-${run.programId}')));
    await app.tapKey('plan-year');
    expect(find.text(app.y('emptyTitle')), findsOneWidget, reason: screenText());

    // The plan it was opened from is there at once.
    await app.tapText(app.y('addPhase'));
    await app.tapKey('year-save');
    var phases = await app.phases();
    expect(phases.single.program?.name, run.program);
    expect(phases.single.sessions, isNotEmpty);

    await app.addRecovery();
    phases = await app.phases();
    expect(phases, hasLength(2));
    expect(phases[1].name, app.y('recovery'));
    expect(day(phases[1].first).isAfter(day(phases[0].last)), isTrue);

    // A day later for the first one is a day later for both; the sheet says so before.
    final before = phases;
    await app.tapKey('year-phase-1');
    await app.tapKey('year-end');
    final to = day(before[0].last).add(const Duration(days: 1, hours: 2));
    await app.tapKey('pick-${to.month}-${to.day}');
    expect(find.text(app.y('alsoMoves').toUpperCase()), findsOneWidget, reason: screenText());
    await app.tapKey('year-save');
    phases = await app.phases();
    expect(day(phases[0].last), DateTime(to.year, to.month, to.day));
    expect(day(phases[1].first).isAfter(day(before[1].first)), isTrue);

    await app.tapKey('year-phase-2');
    await app.tapKey('year-remove');
    await app.tapKey('year-save');
    expect(await app.phases(), hasLength(1));
    expect(app.state.home!.run!.id, run.id);
    expect(app.state.home!.run!.program, run.program);
  });

  testWidgets('two phases on one day cannot be saved, and it is said', (tester) async {
    final app = await Harness.start(tester);
    await app.openPage();
    await app.tapText(app.y('addPhase'));
    await tester.enterText(find.byKey(const Key('year-name')), 'Holiday');
    await app.settle();
    await app.tapKey('year-save');
    final holiday = (await app.phases()).single;
    await app.tapKey('year-add');
    expect(find.text(app.y('pName')), findsOneWidget, reason: screenText());
    await tester.enterText(find.byKey(const Key('year-name')), 'Another');
    await app.settle();
    await app.tapKey('year-first');
    await app.tapKey('month-before');
    final first = day(holiday.first);
    if (find.byKey(Key('pick-${first.month}-${first.day}')).evaluate().isEmpty) {
      await app.tapKey('month-after');
    }
    await app.tapKey('pick-${first.month}-${first.day}');
    expect(find.text(app.y('pOverlap')), findsOneWidget, reason: screenText());
    await app.tapKey('year-save');
    expect(await app.phases(), hasLength(1));
  });

  for (final language in ['en', 'zh']) {
    testWidgets('fits 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      await app.openPage();
      await app.tapText(app.y('addPhase'));
      await tester.enterText(find.byKey(const Key('year-name')), 'A long name for a phase');
      await app.settle();
      await app.tapKey('year-first');
      await app.tapKey('year-first');
      await app.tapKey('year-save');
      await app.addRecovery();
      await app.tapKey('year-phase-1');
      await app.tapKey('year-start');
      expect(find.byKey(const Key('year-outcome')), findsOneWidget, reason: screenText());
    });
  }
}
