// The plan editor on the real core: a copy of a built-in plan, a plan from nothing, a day
// as text, a draft that outlives leaving, and what fits on a small phone with large text.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/plans/editor/editor_api.dart';
import 'package:fittin/features/plans/editor/editor_strings.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:fittin/features/plans/plans_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const gzclp = 'gzclp-4day-12week';

extension on Harness {
  String e(String key, [Map<String, Object?> values = const {}]) => state.s.es(key, values);

  Future<void> tapKey(String key) async {
    final finder = find.byKey(Key(key));
    // A list builds what is far down only when it is scrolled there.
    await show(finder);
    await tap(finder.last);
  }

  Future<void> openEditor(String plan) async {
    await openTab('plans');
    await tap(find.byKey(Key('plan-$plan')));
    await tester.tap(find.byKey(const Key('plan-edit')));
    await settle();
  }

  /// The draft as it is kept on the phone.
  Future<ProgramForm> draftForm(String? id) async {
    await settle(frames: const Duration(seconds: 2));
    return (await tester.runAsync(() => core.draft(id)))!.form!;
  }

  Future<void> type(String text) async {
    for (final digit in text.split('')) {
      await tester.tap(
        find.descendant(of: find.byKey(const Key('set-keys')), matching: find.text(digit)).last,
      );
      await tester.pump();
    }
  }

  Future<List<ProgramCard>> own() async => [
    ...(await tester.runAsync(core.programs))!.where((program) => !program.builtin),
  ];

  Future<ProgramForm> form(String id) async => (await tester.runAsync(() => core.programForm(id)))!;

  Future<void> leave() async {
    state.navigator.currentState!.popUntil((route) => route.isFirst);
    await settle(frames: const Duration(milliseconds: 800));
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('a built-in plan is changed as a copy: a rep typed on the keys, a name', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final before = await app.form(gzclp);
    await app.openEditor(gzclp);
    expect(find.text(app.e('copiesBuiltin')), findsOneWidget, reason: screenText());
    await tester.enterText(find.byKey(const Key('plan-name')), 'My GZCLP');
    await app.settle();
    await app.tapKey('day-card-1');
    await app.tapKey('slot-card-1');
    await app.tapKey('cell-0-reps');
    await app.type('4');
    await app.tapKey('keys-hide');
    app.state.navigator.currentState!.pop();
    await app.settle();
    app.state.navigator.currentState!.pop();
    await app.settle();
    await app.tapKey('editor-save');
    final own = await app.own();
    expect(own.single.name, 'My GZCLP');
    expect(find.text('My GZCLP'), findsWidgets, reason: 'the page of the copy');
    final track = before.blocks.first.weeks.first.days.first.slots.first.track;
    List<int> reps(ProgramForm form) => [
      for (final group in form.tracks.firstWhere((one) => one.id == track).stages.first.groups)
        if (group.reps case RepsFixed(:final reps) || RepsAmrap(min: final reps)) reps,
    ];
    final after = await app.form(own.single.id);
    expect(reps(after).first, 4, reason: '${reps(before)} became ${reps(after)}');
    expect(await app.form(gzclp), before, reason: 'the built-in plan stays as it is');
  });

  testWidgets('a plan from nothing: a day written as text, saved, ready to start', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    await app.tapKey('plan-new');
    await tester.enterText(find.byKey(const Key('plan-name')), 'Three days');
    await app.settle();
    await app.tapKey('day-card-1');
    await app.tapText(app.e('asText'));
    // A mistake says where it is, and what was typed stays.
    await tester.enterText(find.byKey(const Key('plan-text')), 'Squat: 3xx5 80%');
    await app.settle();
    expect(find.byKey(const Key('text-says')), findsOneWidget);
    expect(find.text('Squat: 3xx5 80%'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('plan-text')),
      'Squat: 3x5 80%\nBench Press: 1x1 @8, 4x3 -10%',
    );
    await app.settle();
    await app.tapText(app.e('asList'));
    expect(find.byKey(const Key('slot-card-2')), findsOneWidget, reason: screenText());
    app.state.navigator.currentState!.pop();
    await app.settle();
    await app.tapKey('editor-save');
    final own = await app.own();
    expect((own.single.name, own.single.exercises), ('Three days', 2));
    expect(find.byKey(const Key('plan-start')), findsOneWidget, reason: screenText());
    // It is the lifter's own: the next change is made in place.
    await tester.tap(find.byKey(const Key('plan-edit')));
    await app.settle();
    expect(find.text(app.e('copiesBuiltin')), findsNothing);
    await tester.enterText(find.byKey(const Key('plan-name')), 'Two lifts');
    await app.settle();
    await app.tapKey('editor-save');
    expect([for (final plan in await app.own()) plan.name], ['Two lifts']);
  });

  testWidgets('what was changed is there again after leaving, until it is dropped', (tester) async {
    final app = await Harness.start(tester);
    await app.openEditor(gzclp);
    await tester.enterText(find.byKey(const Key('plan-name')), 'Half done');
    await app.settle(frames: const Duration(seconds: 2));
    await app.leave();
    await app.openEditor(gzclp);
    expect(find.text('Half done'), findsOneWidget, reason: screenText());
    expect(find.text(app.e('wasKept')), findsOneWidget);
    await app.tapKey('editor-menu');
    await app.tapKey('editor-drop');
    expect(find.text('Half done'), findsNothing);
    await app.settle(frames: const Duration(seconds: 2));
    expect((await tester.runAsync(() => app.core.draft(gzclp)))!.form, isNull);
  });

  testWidgets('a new plan that was not saved waits in the library', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    expect(find.byKey(const Key('plan-begun')), findsNothing);
    await app.tapKey('plan-new');
    await tester.enterText(find.byKey(const Key('plan-name')), 'Begun');
    await app.settle(frames: const Duration(seconds: 2));
    await app.leave();
    expect(find.text('Begun'), findsOneWidget, reason: screenText());
    await app.tapKey('plan-begun');
    expect(find.byKey(const Key('editor-save')), findsOneWidget);
    expect(find.text('Begun'), findsWidgets);
  });

  testWidgets('an exercise is picked, copied, deleted, and back with undo', (tester) async {
    final app = await Harness.start(tester);
    await app.openEditor(gzclp);
    await app.tapKey('day-card-1');
    final count = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('slot-card-'),
      skipOffstage: false,
    );
    final before = count.evaluate().length;
    await app.tapKey('add-exercise');
    await tester.enterText(find.byKey(const Key('exercise-search')), 'front squat');
    await app.settle(frames: const Duration(seconds: 1));
    await app.settle();
    await app.tapKey('exercise-front_squat');
    if (find.byKey(const Key('pick-done')).evaluate().isNotEmpty) await app.tapKey('pick-done');
    if (find.byKey(const Key('slot-card-1')).evaluate().isEmpty) {
      app.state.navigator.currentState!.pop();
      await app.settle();
    }
    expect(count.evaluate().length, before + 1, reason: screenText());
    await app.tapKey('slot-grip-1');
    await app.tapKey('slot-delete');
    expect(count.evaluate().length, before);
    await app.tapText(app.e('undo'));
    expect(count.evaluate().length, before + 1);
  });

  testWidgets('a set goes on without a rest, with less weight', (tester) async {
    final app = await Harness.start(tester);
    await app.openEditor(gzclp);
    await app.tapKey('day-card-1');
    await app.tapKey('slot-card-2');
    await app.tapKey('cell-0-sets');
    await app.tapKey('row-options');
    await app.tapKey('row-drops');
    // The first drop is there at once; the next one is like it.
    await app.tapKey('drop-add');
    expect(find.byKey(const Key('drop-reps-1')), findsOneWidget, reason: screenText());
    await app.tapKey('drop-remove-1');
    await app.tapKey('drop-load-0');
    await app.tapText('30');
    await tester.tapAt(const Offset(20, 20));
    await app.settle();
    expect(find.byKey(const Key('drops-0')), findsOneWidget, reason: screenText());
    app.state.navigator.currentState!.pop();
    await app.settle();
    app.state.navigator.currentState!.pop();
    await app.settle();
    await app.tapKey('editor-save');
    final after = await app.form((await app.own()).single.id);
    final drops = [
      for (final track in after.tracks)
        for (final stage in track.stages)
          for (final group in stage.groups) ...group.drops,
    ];
    expect(drops.map((drop) => drop.load), [const DropLoadFormLess(percent: 30)]);
  });

  testWidgets('one week is changed alone, and a week is added', (tester) async {
    final app = await Harness.start(tester);
    final before = await app.form(gzclp);
    await app.openEditor(gzclp);
    await app.tapKey('week-options');
    await app.tapKey('week-split');
    await app.tapKey('split-3');
    // The third week stands alone now and is made a light one.
    await app.tapKey('week-options');
    await app.tap(
      find
          .descendant(
            of: find.byKey(const Key('week-kind')),
            matching: find.text(app.state.s.ps('kindDeload')),
          )
          .last,
    );
    app.state.navigator.currentState!.pop();
    await app.settle();
    expect(
      find.byKey(const Key('run-4'), skipOffstage: false),
      findsOneWidget,
      reason: screenText(),
    );
    // The weeks scroll sideways; the way to one more is at their end.
    await tester.drag(find.byKey(const Key('run-3')), const Offset(-500, 0));
    await app.settle();
    await app.tapKey('add-week');
    await app.tapKey('editor-save');
    final after = await app.form((await app.own()).single.id);
    List<WeekKind> kinds(ProgramForm form) => [
      for (final block in form.blocks)
        for (final week in block.weeks) week.kind,
    ];
    expect(kinds(after)[2], const WeekKindDeload());
    expect(kinds(after)[1], kinds(before)[1]);
    expect(kinds(after), hasLength(kinds(before).length + 1));
  });

  testWidgets('changes are taken back, done again, and gone to in the list', (tester) async {
    final app = await Harness.start(tester);
    await app.openEditor(gzclp);
    expect(find.byKey(const Key('editor-undo')), findsNothing);
    await tester.enterText(find.byKey(const Key('plan-name')), 'Mine');
    await app.settle(frames: const Duration(seconds: 1));
    await app.tapKey('day-grip-1');
    await app.tapKey('day-copy');
    expect(find.byKey(const Key('day-card-5'), skipOffstage: false), findsOneWidget);
    await app.tapKey('editor-undo');
    expect(find.byKey(const Key('day-card-5'), skipOffstage: false), findsNothing);
    await app.tap(find.text(app.e('redo')));
    expect(find.byKey(const Key('day-card-5'), skipOffstage: false), findsOneWidget);
    await app.tapKey('editor-menu');
    await app.tapKey('editor-history');
    expect(find.byKey(const Key('step-2')), findsOneWidget, reason: screenText());
    expect(find.textContaining('→  Mine'), findsOneWidget, reason: screenText());
    // One day more is one day more, and no change of those behind it.
    expect(find.textContaining('${app.e('diffNone')}  →  '), findsOneWidget, reason: screenText());
    await app.tapKey('step-0');
    app.state.navigator.currentState!.pop();
    await app.settle();
    expect(find.text('Mine'), findsNothing, reason: screenText());
    await app.tapKey('editor-menu');
    await app.tapKey('editor-redo');
    expect(find.text('Mine'), findsOneWidget, reason: screenText());
  });

  testWidgets('a block is copied, with working weights of its own', (tester) async {
    final app = await Harness.start(tester);
    final before = await app.form(gzclp);
    await app.openEditor(gzclp);
    await app.tapKey('week-options');
    await app.tapKey('block-copy');
    await app.tapKey('editor-save');
    final after = await app.form((await app.own()).single.id);
    expect(after.blocks, hasLength(before.blocks.length + 1));
    Set<String> tracks(BlockForm block) => {
      for (final week in block.weeks)
        for (final day in week.days)
          for (final slot in day.slots) ?slot.track,
    };
    final [one, two, ...] = after.blocks;
    expect(two.weeks, hasLength(one.weeks.length));
    expect(tracks(two), hasLength(tracks(one).length));
    expect(tracks(two).intersection(tracks(one)), isEmpty);
    expect(after.tracks.map((track) => track.id), containsAll(tracks(two)));
  });

  testWidgets('a plan saved elsewhere meets a draft: compared, and nothing is lost', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final id = (await tester.runAsync(
      () => app.core.copyProgram(gzclp, newId: 'user-program:mine'),
    ))!.id;
    await tester.runAsync(app.state.refreshHome);
    await app.openEditor(id);
    Future<void> elsewhere(String name) async {
      final form = await app.form(id);
      await tester.runAsync(
        () => app.core.saveProgram(
          form.copyWith(name: form.name.copyWith(text: name)),
          newId: 'elsewhere',
        ),
      );
    }

    await tester.enterText(find.byKey(const Key('plan-name')), 'My draft');
    await app.settle(frames: const Duration(seconds: 2));
    await elsewhere('Their plan');
    // Save refuses to write over it and shows both.
    await app.tapKey('editor-save');
    expect(find.text(app.e('newerTitle')), findsOneWidget, reason: screenText());
    expect(find.textContaining('My draft', findRichText: true), findsWidgets);
    expect(find.textContaining('Their plan', findRichText: true), findsOneWidget);
    app.state.navigator.currentState!.pop();
    await app.settle();
    expect(find.text('My draft'), findsOneWidget, reason: 'the draft is still there');
    await app.leave();

    // Opened again, the page says it at once. The draft is kept as a copy.
    await app.openTab('plans');
    await app.tap(find.byKey(Key('plan-$id')));
    await tester.tap(find.byKey(const Key('plan-edit')));
    await app.settle();
    expect(find.text(app.e('newerTitle')), findsOneWidget, reason: screenText());
    await app.tapKey('stale-copy');
    expect((await app.own()).map((plan) => plan.name), unorderedEquals(['Their plan', 'My draft']));
  });

  testWidgets('a day is copied, renamed and deleted', (tester) async {
    final app = await Harness.start(tester);
    await app.openEditor(gzclp);
    await app.tapKey('day-grip-1');
    await app.tapKey('day-copy');
    final names = [
      for (final day in (await app.draftForm(gzclp)).blocks.first.weeks.first.days) day.name.text,
    ];
    expect(names.toSet(), hasLength(5), reason: 'the copy has a name of its own: $names');
    expect(names.any((name) => name.trim().isEmpty), isFalse);
    await app.tapKey('day-card-2');
    await tester.enterText(find.byKey(const Key('day-name')), 'Short day');
    await app.settle();
    app.state.navigator.currentState!.pop();
    await app.settle();
    expect(find.text('Short day'), findsOneWidget, reason: screenText());
    await app.tapKey('day-grip-1');
    await app.tapKey('day-delete');
    await app.tapKey('editor-save');
    final days = (await app.form((await app.own()).single.id)).blocks.first.weeks.first.days;
    expect(days, hasLength(4));
    expect(days.first.name.text, 'Short day');
  });

  testWidgets('how a weight moves is chosen from patterns, and changed rule by rule', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    await app.tapKey('plan-new');
    await tester.enterText(find.byKey(const Key('plan-name')), 'Patterns');
    await app.tapKey('day-card-1');
    await app.tapText(app.e('asText'));
    await tester.enterText(find.byKey(const Key('plan-text')), 'Squat: 3x5');
    await app.settle();
    await app.tapText(app.e('asList'));
    await app.tapKey('slot-card-1');
    await app.tapKey('pattern-card');
    await app.tapKey('pattern-add');
    await app.tapKey('pattern-use');
    Future<ProgramForm> kept() async {
      await app.settle(frames: const Duration(seconds: 2));
      return (await tester.runAsync(() => app.core.draft(null)))!.form!;
    }

    final form = await kept();
    final slot = form.blocks.first.weeks.first.days.first.slots.single;
    final pattern = await tester.runAsync<PatternForm?>(
      () => app.core.pattern(slot, form.tracks.single),
    );
    expect(pattern, isA<PatternFormAddWeight>());
    // The full rules are one tap further in.
    await app.tapKey('pattern-card');
    await app.tapKey('pattern-rules');
    expect(find.byKey(const Key('stage-1')), findsOneWidget, reason: screenText());
    await app.tapKey('add-step');
    expect((await kept()).tracks.single.stages.length, form.tracks.single.stages.length + 1);
  });

  testWidgets('Save goes to what is wrong and says it', (tester) async {
    final app = await Harness.start(tester);
    await app.openEditor(gzclp);
    await tester.enterText(find.byKey(const Key('plan-name')), ' ');
    await app.settle();
    await app.tapKey('editor-save');
    expect(await app.own(), isEmpty);
    expect(find.byKey(const Key('problem-line')), findsOneWidget, reason: screenText());
  });

  for (final (language, scale) in [('en', 1.0), ('en', 1.3), ('zh', 1.0), ('zh', 1.3)]) {
    testWidgets('fits 320 × 640 at text scale $scale: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      void expectFits(String where) {
        expectTargets(tester, where);
        expectWhole(
          tester,
          where,
          except: find.descendant(
            of: find.byWidgetPredicate((one) => '${one.runtimeType}' == '_Path'),
            matching: find.byType(RichText),
          ),
        );
      }

      Future<void> through(String where) async {
        final page = find.byKey(const Key('editor-page')).last;
        for (var i = 0; i < 12; i++) {
          expectFits(where);
          await tester.drag(page, const Offset(0, -260));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.drag(page, const Offset(0, 6000));
        await app.settle();
      }

      Future<void> back() async {
        app.state.navigator.currentState!.pop();
        await app.settle();
      }

      await app.openEditor(gzclp);
      await through('plan');
      await app.tapKey('week-options');
      expectFits('week');
      await back();
      await app.tapKey('editor-menu');
      expectFits('menu');
      await back();
      await app.tapKey('day-card-1');
      await through('day');
      await app.tapKey('slot-grip-1');
      expectFits('options of an exercise');
      await back();
      await app.tapText(app.e('asText'));
      await through('day as text');
      await app.tapText(app.e('asList'));
      await app.tapKey('slot-card-1');
      await through('exercise');
      for (final field in ['reps', 'weight']) {
        await app.tapKey('cell-0-$field');
        expectFits('keys for $field');
        await app.tapKey('keys-hide');
      }
      for (final row in ['slot-rest', 'slot-start', 'slot-labels', 'pattern-card']) {
        await app.tapKey(row);
        expectFits(row);
        await back();
      }
      expect(find.byType(Toast), findsNothing, reason: 'nothing went wrong on the way');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
