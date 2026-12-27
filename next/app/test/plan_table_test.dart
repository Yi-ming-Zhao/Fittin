// A plan from a table on the real core: a file, pasted cells, cells changed in a range, what
// cannot be read, exercises into an open day; then the page to print and the calendar.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/plans/editor/editor_api.dart';
import 'package:fittin/features/plans/editor/editor_strings.dart';
import 'package:fittin/features/plans/plan_detail_screen.dart';
import 'package:fittin/features/plans/plan_table_strings.dart';
import 'package:fittin/features/plans/table_grid.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const gzclp = 'gzclp-4day-12week';

const _table =
    'Workout,Exercise,Sets,Reps,Weight,Unit,Rest\n'
    'Legs,Squat,3,5,100,kg,180\n'
    'Legs,Leg Press,3,8-12,220,lb,90\n'
    'Push,Bench Press,1,5+,80,kg,\n';

extension on Harness {
  PlanTableWords get w => PlanTableWords(state.s);
  Finder key(String name) => find.byKey(Key(name));

  Future<void> tapKey(String name) async {
    await show(key(name));
    await tap(key(name).last);
  }

  Future<void> openTable() async {
    await openTab('plans');
    await tapKey('plan-import');
    await tapKey('plan-table');
  }

  Future<void> choose(String name, String text) async {
    phone.files.choose(name, text);
    await tapKey('table-file');
    await settle(frames: const Duration(milliseconds: 600));
  }

  /// The text of a cell, by its place from 0.
  String cell(int row, int column) => tester
      .widget<Text>(find.descendant(of: key('grid-$row-$column'), matching: find.byType(Text)))
      .data!;

  Future<List<ProgramCard>> own() async => [
    ...(await tester.runAsync(core.programs))!.where((program) => !program.builtin),
  ];

  void copied(String text) => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => call.method == 'Clipboard.getData' ? {'text': text} : null,
  );
}

void main() {
  setUpAll(loadFonts);

  test('cells are read as the core reads them, and a range is named like in a spreadsheet', () {
    expect(cellsOf('a,"b, ""c""\nd"\r\n\r\n1, 2 '), [
      ['a', 'b, "c"\nd'],
      ['1', '2'],
    ]);
    expect(cellsOf('a\tb,c\n'), [
      ['a', 'b,c'],
    ]);
    expect(cellsOf('"a'), isNull);
    expect(rangeName(const CellRange(3, 2, 1, 1)), 'B2:C4');
    expect(columnName(27), 'AB');
    final grid = TableGrid([
      ['a', 'b'],
      ['1', '2'],
      ['3'],
    ]);
    grid
      ..select(const CellRange(1, 1, 2, 1))
      ..fillDown();
    expect(grid.cells.last, ['3', '2']);
    grid.select(const CellRange(2, 0));
    grid.paste([
      ['x', 'y', 'too wide'],
      ['z'],
    ]);
    expect(grid.cells.skip(2), [
      ['x', 'y'],
      ['z', ''],
    ]);
    grid
      ..undo()
      ..undo();
    expect(grid.cells.last, ['3', '']);
  });

  testWidgets('a file becomes a plan, in kilograms and pounds', (tester) async {
    final app = await Harness.start(tester);
    await app.openTable();
    await app.choose('Block one.csv', _table);
    await app.show(app.key('table-day-2'));
    expect(find.text('Legs'), findsWidgets, reason: screenText());
    expect(await app.own(), isEmpty, reason: 'nothing is saved yet');
    await app.tapKey('table-make');
    await app.settle(frames: const Duration(milliseconds: 800));
    expect(find.byType(PlanDetailScreen), findsOneWidget, reason: screenText());
    final plan = (await app.own()).single;
    expect(plan.name, 'Block one');
    final form = (await tester.runAsync(() => app.core.programForm(plan.id)))!;
    final days = form.blocks.single.weeks.single.days;
    expect([for (final day in days) day.name.text], ['Legs', 'Push']);
    expect(
      [for (final slot in days.first.slots) (slot.groups.single.load as LoadFormFixed).weight.unit],
      [const WeightUnitKg(), const WeightUnitLbs()],
    );
  });

  testWidgets('pasted cells: the unit is asked, a wrong cell is found and put right', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openTable();
    await app.tapKey('table-paste');
    await tester.enterText(
      app.key('table-text'),
      'Exercise\tSets\tReps\tWeight\nSquat\t3\t5\t100\nBench Press\t3\tfive\t80',
    );
    await app.settle();
    await app.tapKey('table-read');
    await app.settle(frames: const Duration(milliseconds: 600));
    await app.tap(find.descendant(of: app.key('table-unit'), matching: find.text('kg')));
    await app.settle(frames: const Duration(milliseconds: 600));
    expect(app.key('table-make'), findsNothing);
    expect(find.textContaining('“five” is not a number of reps'), findsOneWidget);
    // The problem leads to its cell.
    await app.tapKey('table-issue-3');
    expect(tester.widget<Text>(app.key('table-range')).data, startsWith('C3'));
    final cell = tester.getRect(app.key('grid-2-2'));
    expect(cell.bottom, lessThanOrEqualTo(tester.getRect(app.key('table-dock')).top));
    expect(
      cell.right,
      lessThanOrEqualTo(tester.view.physicalSize.width / tester.view.devicePixelRatio),
    );
    await tester.enterText(app.key('table-value'), '8');
    await app.settle(frames: const Duration(milliseconds: 600));
    expect(app.cell(2, 2), '8');
    await app.tapKey('table-done');
    await app.show(app.key('table-make'));
    expect(app.key('table-make'), findsOneWidget, reason: screenText());
  });

  testWidgets('a range gets one value, is filled down and pasted over; a row more', (tester) async {
    final app = await Harness.start(tester);
    await app.openTable();
    await app.choose('plan.csv', _table);
    expectWhole(tester, 'the table');
    await app.tapKey('grid-1-2');
    await app.tapKey('table-to');
    await app.tapKey('grid-3-2');
    expect(tester.widget<Text>(app.key('table-range')).data, 'C2:C4 · ${app.w.cellsChosen(3)}');
    await tester.enterText(app.key('table-value'), '4');
    await app.settle(frames: const Duration(milliseconds: 600));
    expect([for (var i = 1; i < 4; i++) app.cell(i, 2)], ['4', '4', '4']);
    await app.tapKey('table-undo');
    expect([for (var i = 1; i < 4; i++) app.cell(i, 2)], ['3', '3', '1']);
    await app.tapKey('table-fill');
    expect(app.cell(3, 2), '3');
    // Two cells copied from a spreadsheet, from the second row on.
    app.copied('5\t6\n7\t8\n');
    await app.tapKey('grid-2-2');
    await app.tapKey('table-over');
    expect([app.cell(2, 2), app.cell(2, 3), app.cell(3, 2), app.cell(3, 3)], ['5', '6', '7', '8']);
    await app.tapKey('table-done');
    await app.tapKey('table-row');
    expect(app.cell(4, 0), 'Push', reason: 'the same day as the row above');
    expect(app.cell(4, 1), '', reason: 'its exercise is asked');
    await tester.enterText(app.key('table-value'), 'Dip');
    await app.settle(frames: const Duration(milliseconds: 600));
    await app.settle();
    expect(find.text(app.w.becomes, skipOffstage: false), findsOneWidget, reason: screenText());
  });

  testWidgets('exercises of a table go into the day that is open', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    await app.tapKey('plan-new');
    await app.tapKey('day-card-1');
    await app.tapKey('editor-menu');
    await app.tapKey('day-table');
    await app.choose('plan.csv', _table);
    await app.tapKey('table-make');
    await app.settle(frames: const Duration(milliseconds: 800));
    expect(app.key('slot-card-3'), findsOneWidget, reason: screenText());
    expect(find.text('Leg Press'), findsWidgets);
    await app.settle(frames: const Duration(seconds: 2));
    final kept = (await tester.runAsync(() => app.core.draft(null)))!.form!;
    expect(kept.blocks.first.weeks.first.days.first.slots, hasLength(3));
    // One step: it is taken back at once.
    await app.tap(find.text(app.state.s.es('undo')).last);
    expect(app.key('slot-card-1'), findsNothing);
  });

  testWidgets('a plan is given as a page to print, a day as an event', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    await app.tapKey('plan-$gzclp');
    await app.tapKey('plan-more');
    await app.tapKey('plan-print');
    final page = app.phone.files.given.single;
    expect(page.name, endsWith('.html'));
    expect(page.mime, 'text/html');
    expect(page.text, contains('<li>Squat: '));
    await tester.scrollUntilVisible(
      app.key('plan-day-2'),
      200,
      scrollable: find
          .descendant(of: app.key('plan-detail'), matching: find.byType(Scrollable))
          .first,
    );
    await app.tapKey('plan-day-2');
    await app.tapKey('day-calendar');
    await app.tap(
      find.text(MaterialLocalizations.of(tester.element(find.byType(Dialog))).okButtonLabel),
    );
    final event = app.phone.files.given.last;
    expect(event.name, endsWith('.ics'));
    expect(event.mime, 'text/calendar');
    expect(event.text, contains('BEGIN:VEVENT'));
    final now = DateTime.now();
    String two(int n) => '$n'.padLeft(2, '0');
    expect(event.text, contains('DTSTART;VALUE=DATE:${now.year}${two(now.month)}${two(now.day)}'));
  });

  for (final language in ['en', 'zh']) {
    testWidgets('fits 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      await app.openTab('plans');
      await app.tapKey('plan-import');
      expectTargets(tester, 'get a plan');
      expectWhole(tester, 'get a plan');
      await app.tapKey('plan-table');
      expectTargets(tester, 'start');
      expectWhole(tester, 'start');
      await app.tapKey('table-empty');
      expectTargets(tester, 'cells');
      await app.tapKey('table-done');
      await app.tapKey('table-other');
      await app.choose('plan.csv', _table);
      await app.show(app.key('table-make'));
      expectTargets(tester, 'result');
    });
  }
}
