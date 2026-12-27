// The set card, the classic list and the summary on the real core: every way to log, skip
// and move, the rest, the pads, the RPE, and that all of it fits and can be hit.
@TestOn('vm')
library;

import 'package:fittin/app/ids.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/me/me_strings.dart';
import 'package:fittin/features/plans/editor/editor_api.dart';
import 'package:fittin/features/session/card_stack.dart';
import 'package:fittin/widgets/set_words.dart';
import 'package:fittin/features/session/session_screen.dart';
import 'package:fittin/widgets/set_strings.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_channel.dart';
import 'helpers.dart';

extension on Harness {
  Future<String> openDay() async {
    await startProgram(max: 100);
    await tap(find.byKey(const Key('start-day')));
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
    return (await tester.runAsync(core.home))!.open.single.id;
  }

  Future<List<SetView>> sets(String workout) async => [
    for (final entry in (await tester.runAsync(() => core.workout(workout)))!.entries)
      ...entry.sets,
  ];

  /// Goes to the first set that is not a warm-up, as a swipe would.
  Future<SetView> toWork() async {
    final set = session.view!.entries.first.sets.firstWhere((set) => set.role is RoleWork);
    session.pick(set.id);
    await settle();
    return set;
  }

  String? get now => session.current?.set.id;
}

void main() {
  testWidgets('a tap on Log set logs the set as it shows, the next card is current', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final before = await app.sets(workout);
    expect(app.now, before.first.id);
    expect(find.textContaining(RegExp(r'^WARM-UP 1 / \d$')), findsOneWidget, reason: screenText());
    await app.tap(find.byKey(const Key('done')));
    final after = await app.sets(workout);
    expect(after.first.done?.weight, before.first.aimWeight);
    expect(after.first.done?.reps, before.first.aimReps);
    expect(app.now, before[1].id);
    expect(find.byKey(const Key('rest')), findsOneWidget);
  });

  testWidgets('quick flicks, all their moves in one frame, each go one card on', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final order = [for (final set in await app.sets(workout)) set.id];
    final at = tester.getCenter(find.byKey(const Key('set-card')));
    for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
      for (var i = 0; i < 2; i++) {
        final before = order.indexOf(app.now!);
        final gesture = await tester.startGesture(at, kind: kind);
        for (var step = 0; step < 4; step++) {
          await gesture.moveBy(
            const Offset(-37.5, 0),
            timeStamp: Duration(milliseconds: 4 * step + 4),
          );
        }
        await gesture.up(timeStamp: const Duration(milliseconds: 18));
        await tester.pump(const Duration(milliseconds: 16));
        await app.settle();
        expect(order.indexOf(app.now!), before + 1, reason: '$kind, flick ${i + 1}');
        expect(tester.getCenter(find.byKey(const Key('set-panel'))).dx, closeTo(at.dx, 0.5));
      }
    }
  });

  testWidgets('a swipe that begins while the next card still comes forward counts', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final order = [for (final set in await app.sets(workout)) set.id];
    final at = tester.getCenter(find.byKey(const Key('set-card')));
    for (var flick = 0; flick < 3; flick++) {
      final gesture = await tester.startGesture(at);
      for (var step = 0; step < 10; step++) {
        await gesture.moveBy(const Offset(-15, 0));
        // Long enough that the card before it arrives with the finger still down.
        await tester.pump(const Duration(milliseconds: 40));
      }
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 16));
    }
    await app.settle();
    expect(app.now, order[3]);
    expect(tester.getCenter(find.byKey(const Key('set-panel'))).dx, closeTo(at.dx, 0.5));
  });

  testWidgets('last time is the same kind of day; from another day it says so', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    // Bench is the heavy lift of day 2 and comes back lighter on day 4.
    for (var day = 0; day < 3; day++) {
      await app.finishDay();
    }
    await app.settle();
    await app.tap(find.byKey(const Key('start-day')));
    final entries = app.session.view!.entries;
    final bench = entries.singleWhere((entry) => entry.exercise.name == 'Bench Press');
    expect(bench.lastTimeOtherDay, isTrue);
    app.session.pick(bench.sets.firstWhere((set) => set.role is RoleWork).id);
    await app.settle();
    expect(find.textContaining(RegExp(r'^Other day \d')), findsOneWidget, reason: screenText());
    await app.tap(find.byKey(const Key('last-time')));
    expect(find.text(app.state.s.ss('lastOtherNote')), findsOneWidget);
  });

  testWidgets('swipes: up logs, down skips, left and right move, a short one does nothing', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final sets = await app.sets(workout);

    await app.swipe(SwipeDirection.up, by: 40);
    expect(app.now, sets.first.id, reason: 'not far enough');
    expect((await app.sets(workout)).first.done, isNull);

    await app.swipe(SwipeDirection.left);
    expect(app.now, sets[1].id);
    await app.swipe(SwipeDirection.right);
    expect(app.now, sets.first.id);
    await app.swipe(SwipeDirection.right);
    expect(app.now, sets.first.id, reason: 'nothing before the first set');

    await app.swipe(SwipeDirection.up);
    expect((await app.sets(workout)).first.done, isNotNull);
    expect(app.now, sets[1].id);

    await app.swipe(SwipeDirection.down);
    final skipped = (await app.sets(workout))[1];
    expect(skipped.skipped, isTrue);
    expect(skipped.done, isNull);
    expect(app.now, sets[2].id);

    // Undo opens it again and goes back to it.
    await app.tap(find.byKey(const Key('dock-undo')));
    expect((await app.sets(workout))[1].skipped, isFalse);
    expect(app.now, sets[1].id);
  });

  testWidgets('the stamp of a swipe shows while the card is dragged', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final card = tester.getCenter(find.byKey(const Key('set-card')));
    final gesture = await tester.startGesture(card);
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byKey(const Key('stamp-up')), findsOneWidget);
    await gesture.moveBy(const Offset(0, 76));
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await app.settle();
    expect(find.byKey(const Key('stamp-up')), findsNothing);
  });

  testWidgets('nothing is drawn while nothing changes, with a rest once a second', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    Future<int> frames() async {
      var frames = 0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (tester.binding.hasScheduledFrame) frames++;
      }
      return frames;
    }

    await tester.pump(const Duration(seconds: 2));
    expect(await frames(), 0, reason: 'only the clock in the bar, once a second');
    await app.tap(find.byKey(const Key('done')));
    // The toast and the new card come to rest first.
    await tester.pump(const Duration(seconds: 8));
    await tester.pump(const Duration(seconds: 2));
    expect(await frames(), lessThan(25), reason: 'the digit that rolls, and still in between');
  });

  testWidgets('the rest goes on outside as a pill that leads back', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    await app.tap(find.byTooltip(app.t('back')).last);
    await app.settle(frames: const Duration(seconds: 1));
    expect(find.byKey(const Key('rest-pill')), findsOneWidget, reason: screenText());
    await tester.tap(find.byKey(const Key('rest-pill')));
    await app.settle();
    expect(find.byKey(const Key('set-panel')), findsOneWidget);
  });

  testWidgets('the weight on the pad, and by its quick values', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final work = await app.toWork();
    final aim = work.aimWeight!;
    final at = (await app.sets(workout)).indexWhere((set) => set.id == work.id);
    await app.tap(find.byKey(const Key('weight-row')));
    await app.pad('102.5');
    expect((await app.sets(workout))[at].aimWeight, kg(102.5));
    await app.tap(find.byTooltip(app.t('onlyThis')));
    expect((await app.sets(workout))[at + 1].aimWeight, aim);
    await app.tap(find.byKey(const Key('weight-row')));
    await app.tapText('+2.5');
    expect((await app.sets(workout))[at].aimWeight, kg(105));

    // The reps by their pad and one at a time, from 0 to 99.
    Future<int?> step(IconData icon) async {
      await app.tap(
        find.descendant(of: find.byKey(const Key('reps-steps')), matching: find.byIcon(icon)),
      );
      return app.session.repsOf(app.session.current!.set);
    }

    await app.tap(find.byKey(const Key('reps-row')));
    await app.pad('98');
    expect([await step(Icons.add_rounded), await step(Icons.add_rounded)], [99, 99]);
    await app.tap(find.byKey(const Key('reps-row')));
    await app.pad('1');
    expect([await step(Icons.remove_rounded), await step(Icons.remove_rounded)], [0, 0]);
  });

  testWidgets('a weight in pounds from the converter goes to the set', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final work = await app.toWork();
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tapText(app.state.s.ss('convertLine'));
    // The weight of the set, on a bar of the other unit.
    final found = (await tester.runAsync(
      () => app.core.convert(work.aimWeight!, const WeightUnitLbs()),
    ))!;
    await app.tapText(app.state.s.ms('useForSet'));
    expect(app.session.weightOf(app.session.current!.set), found.loaded);
    expect(found.loaded.unit, const WeightUnitLbs());
  });

  testWidgets('RPE on the ruler: tapped, cleared by the same tap, dragged, and any value', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    expect(find.byType(RpeRuler), findsNothing, reason: 'a warm-up has no RPE');
    final id = (await app.toWork()).id;
    await app.rate(8.5);
    expect(app.session.rpe[id], 8.5);
    expect(find.text(app.t('rpe8_5')), findsOneWidget, reason: screenText());
    await app.rate(8.5);
    expect(app.session.rpe[id], isNull);
    await app.rate(6);
    expect(app.session.rpe[id], 6);
    await app.rate(10, drag: true);
    expect(app.session.rpe[id], 10);
    await app.rate(7, drag: true);
    expect(app.session.rpe[id], 7);
    expect(app.now, id, reason: 'sliding on the ruler is not a swipe of the card');
    // Its left end opens the whole scale.
    await app.rate(5.5);
    await app.tap(find.byKey(const Key('rpe-4.5')));
    expect(app.session.rpe[id], 4.5);
    await app.rate(5.5);
    await app.tap(find.byKey(const Key('rpe-clear')));
    expect(app.session.rpe[id], isNull);

    // A swipe up that begins on the ruler is one of the card, and logs the set.
    final ruler = tester.getCenter(find.byKey(const Key('rpe-ruler')));
    final swipe = await tester.startGesture(ruler);
    for (var i = 0; i < 10; i++) {
      await swipe.moveBy(const Offset(0, -14));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await swipe.up();
    await app.settle();
    expect((await app.sets(workout)).firstWhere((set) => set.id == id).done, isNotNull);
    expect(app.session.rpe, isEmpty);
  });

  testWidgets('the ruler asks about the set just done until it has an answer', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final id = (await app.toWork()).id;
    Future<double?> rpeOf(String id) async =>
        (await app.sets(workout)).firstWhere((set) => set.id == id).done?.rpe;
    String about() => tester.widget<Text>(find.byKey(const Key('rpe-of'))).data!;
    final thisSet = app.state.s.ss('menuSet');
    expect(about(), thisSet);

    // Logged first, rated after it: the answer goes to the set done.
    await app.tap(find.byKey(const Key('done')));
    final second = app.now!;
    expect(second, isNot(id));
    expect(about(), startsWith('Set 1 · '));
    await app.rate(8);
    expect(await rpeOf(id), 8);
    expect(app.session.rpe, isEmpty, reason: 'the next set has none yet');
    // It can still be changed during the rest; after it the ruler is for the next set.
    expect(about(), startsWith('Set 1 · '));
    await app.rate(9);
    expect(await rpeOf(id), 9);
    final left = app.state.rest!.end! - app.state.nowMs();
    await tester.pump(Duration(milliseconds: left.ceil() + 50));
    await app.settle();
    expect(about(), thisSet);
    app.setClock();

    // Rated first, then logged: the ruler goes on with the next set at once.
    await app.rate(8.5);
    expect(app.session.rpe[second], 8.5);
    await app.tap(find.byKey(const Key('done')));
    expect(await rpeOf(second), 8.5);
    expect(about(), thisSet);
    // A done set has its own ruler, whatever the rest says.
    app.session.pick(id);
    await app.settle();
    expect(about(), thisSet);
    await app.rate(9);
    expect(await rpeOf(id), isNull, reason: 'tapped again');
  });

  testWidgets('the last set of a workout is asked about too, and the dock finishes', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final view = (await tester.runAsync(() => app.core.workout(workout)))!;
    final sets = [for (final entry in view.entries) ...entry.sets];
    final sent = app.session.send(
      (_) => [
        for (final set in sets.take(sets.length - 1)) ChangeSkipSet(set: set.id, skipped: true),
        ChangeAim(set: sets.last.id, weight: kg(20), reps: 10),
      ],
    );
    await app.settle();
    await sent;
    expect(app.now, sets.last.id);
    await app.tap(find.byKey(const Key('done')));
    expect(app.now, isNull);
    await app.rate(9);
    expect((await app.sets(workout)).last.done!.rpe, 9);
    await app.tap(find.byKey(const Key('dock-finish')));
    await app.tap(find.byKey(const Key('finish-yes')));
    expect(find.text(app.state.s.su('complete')), findsOneWidget, reason: screenText());
  });

  testWidgets('the sheet of a set keeps every tile in its place, dimmed when it cannot be used', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    Future<Map<String, bool>> tiles() async {
      await app.tap(find.byKey(const Key('dock-more')));
      final found = {
        for (final tile in tester.widgetList<ActionTile>(find.byType(ActionTile)))
          (tile.key! as ValueKey<String>).value.substring(5): tile.onTap != null,
      };
      await app.tap(find.byTooltip(app.t('close')).last);
      return found;
    }

    const order = ['skip', 'add', 'note', 'clear', 'last', 'why', 'replace', 'exercises'];
    final open = await tiles();
    expect(open.keys, order);
    expect(
      [
        for (final MapEntry(:key, :value) in open.entries)
          if (!value) key,
      ],
      ['clear', 'last'],
    );
    await app.more('skip');
    expect((await app.sets(workout)).first.skipped, isTrue);
    await app.swipe(SwipeDirection.right);
    await app.more('skip');
    expect((await app.sets(workout)).first.skipped, isFalse, reason: 'brought back');
    await app.tap(find.byKey(const Key('done')));
    await app.swipe(SwipeDirection.right);
    final done = await tiles();
    expect(done.keys, order);
    expect(
      [
        for (final MapEntry(:key, :value) in done.entries)
          if (!value) key,
      ],
      ['skip', 'last'],
    );
  });

  testWidgets('the last set asks for the reps when the plan says as many as possible', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final entry = (await tester.runAsync(() => app.core.workout(workout)))!.entries.first;
    for (final _ in entry.sets.skip(1)) {
      await app.tap(find.byKey(const Key('done')));
    }
    expect(app.now, entry.sets.last.id);
    final planned = entry.sets.last.planned!.reps as RepsAmrap;
    expect(find.text('${planned.min}+'), findsNothing, reason: 'digits roll one by one');
    // Swiped up without a number: the card comes back and asks.
    await app.swipe(SwipeDirection.up);
    expect((await app.sets(workout))[entry.sets.length - 1].done, isNull);
    expect(find.text(app.state.s.ss('enterReps')), findsWidgets);
    await app.pad('7', done: app.state.s.ss('logSetShort'));
    expect((await app.sets(workout))[entry.sets.length - 1].done!.reps, 7);
    expect(app.session.current!.entry.id, isNot(entry.id), reason: 'the next exercise');
  });

  testWidgets('which set it is, how to swipe, the plan and why, and a tap on the rail', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final view = app.session.view!;
    final (first, s) = (view.entries.first, app.state.s);
    expect(find.text(s.ss('exerciseOf', {'i': 1, 'n': view.entries.length})), findsOneWidget);
    expect(find.byKey(const Key('gesture-hint')), findsOneWidget);
    final segment = find.byType(SetRail);
    await tester.tapAt(
      tester.getCenter(segment) + Offset(tester.getSize(segment).width / 2 - 8, 0),
    );
    await app.settle();
    expect(app.now, first.sets.last.id);
    final work = first.sets.where((set) => set.role is RoleWork).length;
    expect(find.text('SET $work / $work'), findsOneWidget, reason: screenText());
    expect(find.text(s.ss('roleAmrap')), findsOneWidget);
    await app.tap(find.byKey(const Key('prescribed')));
    expect(find.text(s.t('sugNeverChanges')), findsOneWidget, reason: screenText());
  });

  testWidgets('the classic list logs with the same commands', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tapText(app.state.s.ss('modeClassic'));
    await app.tap(find.byTooltip(app.t('close')).last);
    expect(app.state.logsInList, isTrue);
    expect(find.byKey(const Key('set-card')), findsNothing);
    final sets = await app.sets(workout);
    expect(find.byKey(Key('set-row-${sets.first.id}')), findsOneWidget);
    await app.tap(find.byKey(const Key('done')));
    expect((await app.sets(workout)).first.done, isNotNull);
    expect(app.now, sets[1].id);
    expect(find.byKey(const Key('rest')), findsOneWidget);
    await app.tap(find.byKey(Key('set-row-${sets.first.id}')));
    expect(find.byKey(const Key('next-set')), findsOneWidget);
    await app.tap(find.byKey(Key('set-row-${sets[2].id}')));
    await app.more('skip');
    expect((await app.sets(workout))[2].skipped, isTrue);
  });

  testWidgets('what followed a set without a rest: added, corrected, and taken away', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final id = (await app.toWork()).id;
    Future<SetView> read() async => (await app.sets(workout)).firstWhere((set) => set.id == id);
    await app.tap(find.byKey(const Key('dock-more')));
    expect(find.byKey(const Key('set-drops')), findsNothing, reason: 'the set is not done');
    await app.tap(find.byTooltip(app.t('close')).last);
    await app.tap(find.byKey(const Key('done')));
    // The next set is current; the sheet still offers it for the one just done.
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tap(find.byKey(const Key('set-drops')));
    await app.tap(find.byKey(const Key('drop-add')));
    await app.pad('60');
    await app.pad('8');
    await app.tap(find.byKey(const Key('drop-add')));
    await app.pad('40');
    await app.pad('12');
    await app.tap(find.byKey(const Key('drop-reps-1')));
    await app.pad('15');
    await app.tap(find.byKey(const Key('drops-save')));
    expect((await read()).drops, [
      DropSet(weight: kg(60), reps: 8),
      DropSet(weight: kg(40), reps: 15),
    ]);
    await app.tap(find.byKey(const Key('dock-more')));
    expect(find.text('60 × 8 · 40 × 15'), findsOneWidget, reason: screenText());
    await app.tap(find.byKey(const Key('set-drops')));
    await app.tap(find.byKey(const Key('drop-remove-1')));
    await app.tap(find.byKey(const Key('drop-remove-0')));
    await app.tap(find.byKey(const Key('drops-save')));
    expect((await read()).drops, isEmpty);
  });

  testWidgets('drops of the plan are taken with one tap', (tester) async {
    final app = await Harness.start(tester);
    final workout = (await tester.runAsync(() async {
      final core = app.core;
      final form = await core.programForm(null);
      final groups = (await core.readSets('2x6 60kg > 8 40kg')).value!;
      const none = EditText(text: '', saved: {});
      final slot = SlotForm(
        exercise: 'squat',
        name: const EditText(text: 'Squat', saved: {}),
        groups: groups,
        note: none,
        rules: const [],
      );
      final block = form.blocks.first, week = block.weeks.first, day = week.days.first;
      final saved = await core.saveProgram(
        form.copyWith(
          name: const EditText(text: 'Drops', saved: {}),
          blocks: [
            block.copyWith(
              weeks: [
                week.copyWith(
                  days: [
                    day.copyWith(slots: [slot]),
                  ],
                ),
              ],
            ),
          ],
        ),
        newId: 'user-program:${newId()}',
      );
      if (saved is ResponseProgramProblems) fail('${saved.value}');
      final program = (saved as ResponseSavedProgram).value.id;
      await core.startRun(id: newId(), program: program, maxes: const []);
      return core.startWorkout(id: newId(), day: 0);
    }))!;
    await tester.runAsync(app.state.refreshHome);
    await app.settle();
    await app.tap(find.byKey(const Key('continue-workout')));
    final id = (await app.toWork()).id;
    final planned = [DropSet(weight: kg(40), reps: 8)];
    expect(app.session.current!.set.planned!.drops, planned);
    expect(find.textContaining(app.state.s.ss('dropsThen', {'what': '40 × 8'})), findsOneWidget);
    await app.tap(find.byKey(const Key('done')));
    await app.tapText(app.state.s.ss('dropsAskDid'));
    final set = (await app.sets(workout.id)).firstWhere((set) => set.id == id);
    expect(set.drops, planned);
  });

  testWidgets('what the lifter saw in a set is kept, all of it, and can be taken back', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final id = (await app.toWork()).id;
    Future<SetView> read() async => (await app.sets(workout)).firstWhere((set) => set.id == id);
    await app.tap(find.byKey(const Key('done')));
    expect((await read()).e1rm, isNotNull);
    Future<void> open() async {
      await app.tap(find.byKey(const Key('dock-more')));
      await app.tap(find.byKey(const Key('set-saw')));
    }

    await open();
    await app.tap(find.byKey(const Key('saw-missed')));
    expect(find.text(app.state.s.ss('sawCountsMissed')), findsOneWidget);
    await app.tap(find.byKey(const Key('saw-helped')));
    expect(find.text(app.state.s.ss('sawNoMax')), findsOneWidget);
    await app.tap(find.byKey(const Key('saw-not-met')));
    await app.tap(find.byKey(const Key('saw-left-2')));
    await tester.enterText(find.byKey(const Key('saw-setup')), 'Seat 4');
    await app.tap(find.byKey(const Key('saw-save')));
    expect(
      (await read()).observed,
      const Observed(left: 2, outcome: OutcomeAssisted(), standardMet: false, setup: 'Seat 4'),
    );
    expect((await read()).e1rm, isNull);
    await open();
    await app.tap(find.byKey(const Key('saw-helped')));
    await app.tap(find.byKey(const Key('saw-not-met')));
    await app.tap(find.byKey(const Key('saw-save')));
    expect((await read()).observed, const Observed(left: 2, setup: 'Seat 4'));
    expect((await read()).e1rm, isNotNull);
  });

  testWidgets('warm-ups the program does not have are switched off, or left out today', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    final entry = app.session.view!.entries.first;
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tap(find.byKey(const Key('warm-ups')));
    final view = await tester.runAsync(() => app.core.exercise(entry.exercise.id));
    expect(view!.warmUps, isFalse);
    await app.tapText(app.state.s.ss('warmUpsDrop'));
    final now = (await tester.runAsync(() => app.core.workout(workout)))!.entries.first;
    expect(now.sets.where((set) => set.role is RoleWarmup), isEmpty);
    expect(now.sets.where((set) => set.role is RoleWork), isNotEmpty);
  });

  for (final language in ['en', 'zh']) {
    testWidgets('the sheets of a done set fit at 320×640 with text at 1.3: $language', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: phones['320x640']!);
      await app.openDay();
      await app.toWork();
      await app.tap(find.byKey(const Key('done')));
      await app.tap(find.byKey(const Key('dock-more')));
      await app.show(find.byKey(const Key('set-saw')));
      expectTargets(tester, 'set sheet');
      await app.tap(find.byKey(const Key('set-saw')));
      await app.tap(find.byKey(const Key('saw-failed')));
      expectTargets(tester, 'how it went');
      await app.tap(find.byKey(const Key('saw-save')));
      await app.tap(find.byKey(const Key('dock-more')));
      await app.tap(find.byKey(const Key('set-drops')));
      await app.tap(find.byKey(const Key('drop-add')));
      await app.pad('102.5');
      await app.pad('12');
      expectTargets(tester, 'drops');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a set that could not be saved is said, and Try again saves it once', (tester) async {
    late FailingChannel failing;
    final app = await Harness.start(tester, wrap: (real) => failing = FailingChannel(real));
    final workout = await app.openDay();
    failing.failures = 1;
    await app.tap(find.byKey(const Key('done')));
    expect(find.text(app.t('errStorage')), findsWidgets, reason: screenText());
    expect((await app.sets(workout)).first.done, isNull);
    await app.tap(
      find.descendant(of: find.byType(Toast), matching: find.text(app.t('retry'))).last,
    );
    final sets = await app.sets(workout);
    expect([for (final set in sets) set.done != null].where((done) => done), hasLength(1));
    expect(sets.first.done, isNotNull);
  });

  testWidgets('finish says what is not done, keeps training on no, shows the summary on yes', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    final view = (await tester.runAsync(() => app.core.workout(workout)))!;
    await app.tap(find.byKey(const Key('finish')));
    expect(
      find.text(app.state.s.sn('finishNotDone', notDoneCount(view))),
      findsOneWidget,
      reason: screenText(),
    );
    await app.tapText(app.state.s.ss('keepTraining'));
    expect(find.byKey(const Key('set-panel')), findsOneWidget);
    await app.finish();
    expect(find.text(app.state.s.su('complete')), findsOneWidget, reason: screenText());
    expect(find.byKey(const Key('effects')), findsOneWidget);
    // Undone from the summary, the workout goes on.
    await app.tap(find.byTooltip(app.t('undo')).last);
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
  });

  for (final language in ['en', 'zh']) {
    testWidgets('everything fits at 320×640 with text at 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final app = await Harness.start(tester, language: language, size: phones['320x640']!);
      await app.openDay();
      await app.toWork();
      await app.tap(find.byKey(const Key('weight-row')));
      await app.pad('97.5');
      expect(find.byKey(const Key('offer')), findsOneWidget);
      await app.tapText(app.t('changeThem'));
      await app.rate(8);
      await app.tap(find.byKey(const Key('done')));
      for (final key in ['rest', 'exercise-title', 'dock-more', 'prescribed']) {
        await app.tap(find.byKey(Key(key)));
        await app.tap(find.byTooltip(app.t('close')).last);
      }
      await app.more('replace');
      await app.tap(find.byTooltip(app.t('back')).last);
      // Every exercise once, then the classic list.
      for (final entry in app.session.view!.entries) {
        app.session.openExercise(entry.id);
        await app.settle();
      }
      app.session.setMode(LogMode.classic);
      await app.settle();
      await app.tap(find.byKey(const Key('finish')));
      await app.tap(find.byKey(const Key('finish-yes')));
      await app.show(find.byKey(const Key('effects')));
      expect(find.byKey(const Key('effects')), findsOneWidget, reason: screenText());
    });
  }

  for (final MapEntry(key: phone, value: size) in phones.entries) {
    testWidgets('what is tapped between two sets is 56 px and in the lower half: $phone', (
      tester,
    ) async {
      final app = await Harness.start(tester, size: size);
      await app.openDay();
      final handle = tester.ensureSemantics();
      void check(List<String> keys) {
        for (final key in keys) {
          final box = tester.getRect(find.byKey(Key(key)));
          expect(box.height, greaterThanOrEqualTo(Targets.gym), reason: key);
          expect(box.top, greaterThanOrEqualTo(size.height * 0.45), reason: key);
        }
      }

      const between = ['reps-row', 'weight-steps', 'reps-steps', 'done', 'dock-undo', 'dock-more'];
      check(between);
      for (final button in find.byType(StepButton).evaluate()) {
        final box = tester.getSize(find.byWidget(button.widget));
        expect(box.shortestSide, greaterThanOrEqualTo(Targets.gym));
      }
      await app.tap(find.byKey(const Key('done')));
      check(between);
      await app.toWork();
      check([...between, 'rpe-ruler']);
      // A screen reader can do what the swipes do.
      final node = tester.getSemantics(find.byKey(const Key('set-card')));
      expect(node.getSemanticsData().customSemanticsActionIds, isNotEmpty);
      expect(
        CustomSemanticsAction.getAction(node.getSemanticsData().customSemanticsActionIds!.first),
        isNotNull,
      );
      handle.dispose();
    });
  }
}
