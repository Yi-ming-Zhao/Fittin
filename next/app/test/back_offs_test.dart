// Back-off sets that depend on how hard the top set was, on the real core: switched on, changed
// and off in the editor, as text, in a plan of 1.x, and why a set has its weight in the workout.
@TestOn('vm')
library;

import 'dart:convert';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/plans/editor/editor_api.dart';
import 'package:fittin/features/plans/editor/editor_strings.dart';
import 'package:fittin/features/plans/plan_words.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  String e(String key, [Map<String, Object?> values = const {}]) => state.s.es(key, values);

  Future<void> key(String key) async {
    await show(find.byKey(Key(key)));
    await tap(find.byKey(Key(key)).last);
  }

  /// A new plan with this exercise, open at its sets.
  Future<void> openSets(String line) async {
    await openTab('plans');
    await key('plan-new');
    await tester.enterText(find.byKey(const Key('plan-name')), 'Back-offs');
    await settle();
    await key('day-card-1');
    await tapText(e('asText'));
    await tester.enterText(find.byKey(const Key('plan-text')), line);
    await settle();
    await tapText(e('asList'));
    await key('slot-card-1');
  }

  Future<void> options(int row) async {
    await key('cell-$row-sets');
    await key('row-options');
  }

  Future<void> back() async {
    state.navigator.currentState!.pop();
    await settle();
  }

  Future<List<GroupForm>> groups() async {
    await settle(frames: const Duration(seconds: 2));
    final form = (await tester.runAsync(() => core.draft(null)))!.form!;
    return _groupsOf(form);
  }

  Future<ProgramForm> form(String id) async => (await tester.runAsync(() => core.programForm(id)))!;

  Future<ProgramCard> own() async =>
      (await tester.runAsync(core.programs))!.singleWhere((program) => !program.builtin);

  /// A workout of a top single and two back-offs, planned and running.
  Future<void> train(String sets) async {
    await openSets('Squat: $sets');
    await back();
    await back();
    await key('editor-save');
    final id = (await own()).id;
    final home = await tester.runAsync(
      () => core.startRun(id: 'run', program: id, maxes: const []),
    );
    state.navigator.currentState!.popUntil((route) => route.isFirst);
    state.showHome(home!);
    await settle();
    await openTab('today');
    await key('start-day');
  }

  List<SetView> get work => [
    ...session.view!.entries.single.sets.where((set) => set.role is RoleWork),
  ];

  /// Does the top set with this rating, and opens why the next one has its weight.
  Future<void> whyAfter(double? rpe) async {
    final top = work.first;
    await tester.runAsync(
      () => session.send(
        (_) => [
          ChangeRecord(
            set: top.id,
            done: DoneSet(weight: top.aimWeight, reps: 1, rpe: rpe),
          ),
        ],
      ),
    );
    await settle();
    session.pick(work[1].id);
    await settle();
    await key('prescribed');
  }
}

List<GroupForm> _groupsOf(ProgramForm form) => [
  for (final block in form.blocks)
    for (final week in block.weeks)
      for (final day in week.days)
        for (final slot in day.slots) ...slot.groups,
  for (final track in form.tracks)
    for (final stage in track.stages) ...stage.groups,
];

void main() {
  testWidgets('the sets after a top set follow its rating, as far as the lifter says', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openSets('Squat: 1x3 140kg, 4x3 -10%, 2x8 80kg');
    // The top set itself follows nothing.
    await app.options(0);
    expect(find.byKey(const Key('row-drops')), findsOneWidget);
    expect(find.byKey(const Key('row-rated')), findsNothing);
    await app.back();

    await app.options(1);
    await app.key('row-rated');
    expect(find.byKey(const Key('rated-share')), findsNothing);
    await app.key('rated-switch');
    expect(find.textContaining(app.e('lineBackOff', {'pct': '10'})), findsWidgets);
    await app.back();
    expect(find.text('90%, or 88% after RPE 9 or more'), findsOneWidget, reason: screenText());
    expect((await app.groups())[1].rated, const RatedForm(percent: 10, hard: 12));

    // The line in the table leads back to the two shares.
    await app.key('rated-1');
    await app.key('rated-hard');
    await app.pad('92');
    expect(find.byKey(const Key('rated-wrong')), findsOneWidget, reason: '92% is not lighter');
    await app.key('rated-hard');
    await app.pad('85');
    expect(find.byKey(const Key('rated-wrong')), findsNothing);
    await app.back();
    expect((await app.groups())[1].rated, const RatedForm(percent: 10, hard: 15));

    // Any other load stays until there is a rating.
    await app.options(2);
    await app.key('row-rated');
    await app.key('rated-switch');
    expect(
      find.textContaining(RegExp(r'planned weight stays: 80\skg')),
      findsOneWidget,
      reason: screenText(),
    );
    await app.back();
    await app.tapText(app.e('asText'));
    final text = tester.widget<TextField>(find.byKey(const Key('plan-text'))).controller!;
    expect(text.text, '1x3 140kg, 4x3 -10%/-15%, 2x8 80kg r-10%/-12%');

    // Typed, and off again.
    await tester.enterText(find.byKey(const Key('plan-text')), '1x3 140kg, 4x3 -8%/-11%');
    await app.settle();
    await app.tapText(app.e('asTable'));
    expect(find.text('92%, or 89% after RPE 9 or more'), findsOneWidget, reason: screenText());
    await app.key('rated-1');
    await app.key('rated-switch');
    await app.back();
    final off = (await app.groups())[1];
    expect((off.rated, off.load), (null, const LoadFormBackOff(percent: 8)));
  });

  testWidgets('a back-off typed anew keeps one share for both', (tester) async {
    final app = await Harness.start(tester);
    await app.openSets('Squat: 1x3 140kg, 4x3 -10%/-12%');
    await app.key('cell-1-weight');
    await tester.tap(
      find.descendant(of: find.byKey(const Key('set-keys')), matching: find.text('8')).last,
    );
    await app.settle();
    final group = (await app.groups())[1];
    expect(group.load, const LoadFormBackOff(percent: 8));
    expect(group.rated, const RatedForm(percent: 8, hard: 12));
  });

  testWidgets('a plan of 1.7 keeps the rule when it is opened, changed and saved', (tester) async {
    final app = await Harness.start(tester);
    final set = {'targetReps': 5, 'intensity': 1.0};
    final plan = {
      'id': 'old',
      'name': 'Old plan',
      'description': '',
      'phases': [
        {
          'id': 'p',
          'name': 'P',
          'workouts': [
            {
              'id': 'w',
              'name': 'Day 1',
              'exercises': [
                {
                  'id': 'row',
                  'exerciseId': 'row',
                  'name': 'Barbell Row',
                  'stages': [
                    {
                      'id': 's',
                      'name': 'S',
                      'engineConfig': {'topSetBackoff': '88-90/v1'},
                      'sets': [set, set, set],
                      'rules': <Object>[],
                    },
                  ],
                },
              ],
            },
          ],
        },
      ],
    };
    final code = 'fittin-plan:${base64Url.encode(utf8.encode(jsonEncode(plan)))}';
    final id = (await tester.runAsync(() => app.core.importCode(code, newId: 'user-program:old')))!
        .id;
    await tester.runAsync(app.state.refreshHome);
    List<RatedForm?> rated(ProgramForm form) => [for (final group in _groupsOf(form)) group.rated];
    const rule = RatedForm(percent: 10, hard: 12);
    expect(rated(await app.form(id)), [null, rule]);

    await app.openTab('plans');
    await app.key('plan-$id');
    // The plan says it before it is changed.
    final view = (await tester.runAsync(() => app.core.program(id)))!;
    final slot = view.blocks.first.weeks.first.days.first.slots.first;
    expect(loadText(app.state.s, view, slot, slot.groups.last), contains('88% after RPE\u00a09+'));
    await app.key('plan-edit');
    await tester.enterText(find.byKey(const Key('plan-name')), 'Old plan, new name');
    await app.key('day-card-1');
    await app.key('slot-card-1');
    expect(find.byKey(const Key('rated-1')), findsOneWidget, reason: screenText());
    await app.key('cell-0-reps');
    await tester.tap(
      find.descendant(of: find.byKey(const Key('set-keys')), matching: find.text('6')).last,
    );
    await app.settle();
    await app.back();
    await app.back();
    await app.key('editor-save');
    final after = await app.form(id);
    expect(after.name.text, 'Old plan, new name');
    expect(_groupsOf(after).first.reps, const RepsFixed(reps: 6));
    expect(rated(after), [null, rule]);
  });

  testWidgets('why a back-off is lighter: the rating of the top set', (tester) async {
    final app = await Harness.start(tester);
    await app.train('1x1 200kg, 2x5 150kg r-10%/-12%');
    expect(app.work[1].aimWeight!.value, 150);
    await app.whyAfter(9);
    expect(app.work[1].aimWeight!.value, 175);
    expect(
      find.textContaining(
        RegExp(r'You rated the 200\skg top set RPE 9: 88% of it = 176\skg, loaded as 175\skg'),
      ),
      findsOneWidget,
      reason: screenText(),
    );
  });

  testWidgets('the sheet and why fit at 320 × 640 with text at 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final language in ['en', 'zh']) {
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      void fits(String where) {
        expect(tester.takeException(), null, reason: where);
        expectTargets(tester, '$language $where');
        expectWhole(tester, '$language $where', except: _path);
      }

      await app.openSets('Squat: 1x3 140kg, 4x3 -10%/-12%, 2x8 80kg r-10%/-12%');
      fits('table');
      await app.options(2);
      fits('options');
      await app.key('row-rated');
      fits('sheet');
      await app.key('rated-hard');
      fits('pad');
      await app.pad('95');
      fits('not lighter');
      await app.back();
      await app.tapText(app.e('asText'));
      await app.show(find.text(app.e('code12')));
      fits('text');
      await tester.pumpWidget(const SizedBox());
    }
  });
}

final _path = find.descendant(
  of: find.byWidgetPredicate((one) => '${one.runtimeType}' == '_Path'),
  matching: find.byType(RichText),
);
