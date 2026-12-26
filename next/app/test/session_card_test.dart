// The set card, the classic list and the summary on the real core: every way to log, skip
// and move, the rest, the pads, the RPE, and that all of it fits and can be hit.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/session/card_stack.dart';
import 'package:fittin/widgets/set_words.dart';
import 'package:fittin/features/session/session_screen.dart';
import 'package:fittin/widgets/set_strings.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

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

  SessionState get session => tester.state(find.byType(SessionScreen));
  String? get now => session.current?.set.id;
}

void main() {
  testWidgets('a tap on Done logs the set as it shows, the next card is current', (tester) async {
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
    await app.tap(find.byTooltip(app.t('undo')));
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

  testWidgets('the rest runs out: said once, the chips come back, and it can be closed', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    expect(find.byKey(const Key('rest-skip')), findsOneWidget);
    await tester.pump(Duration(seconds: app.state.rest!.seconds + 1));
    await tester.pump();
    expect(app.device.beeps, 1);
    expect(find.byKey(const Key('rest-skip')), findsNothing);
    await app.tap(find.byKey(const Key('rest-close')));
    expect(app.state.rest, isNull);
    expect(find.byKey(const Key('rest')), findsNothing);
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
    await app.tapText(app.t('onlyThis'));
    expect((await app.sets(workout))[at + 1].aimWeight, aim);
    await app.tap(find.byKey(const Key('weight-row')));
    await app.tapText('+2.5');
    expect((await app.sets(workout))[at].aimWeight, kg(105));
  });

  testWidgets('RPE: chosen, cleared by the same tap, and any value from the picker', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    expect(find.byType(RpeChips), findsNothing, reason: 'a warm-up has no RPE');
    final id = (await app.toWork()).id;
    Finder chip(String rpe) => find.descendant(of: find.byType(RpeChips), matching: find.text(rpe));
    await app.tap(chip('8.5'));
    expect(app.session.rpe[id], 8.5);
    await app.tap(chip('8.5'));
    expect(app.session.rpe[id], isNull);
    await app.tap(chip('…'));
    await app.tap(find.byKey(const Key('rpe-4.5')));
    expect(app.session.rpe[id], 4.5);
    await app.tap(chip('4.5'));
    await app.tap(find.byKey(const Key('rpe-clear')));
    expect(app.session.rpe[id], isNull);
    await app.tap(chip('9'));
    await app.tap(find.byKey(const Key('done')));
    Future<double?> logged() async =>
        (await app.sets(workout)).firstWhere((set) => set.id == id).done!.rpe;
    expect(await logged(), 9);

    // During the rest the chips are those of the set just done.
    expect(app.now, isNot(id));
    await app.tap(chip('8'));
    expect(await logged(), 8);
    expect(app.session.rpe, isEmpty, reason: 'the next set has none yet');
    expect(find.text('RPE 8 · ${app.t('rpe8')}'), findsOneWidget, reason: screenText());
    await app.tap(chip('8'));
    expect(await logged(), isNull);
    expect(find.text(app.state.s.ss('rpeAsk')), findsOneWidget);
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
    await app.pad('7');
    expect((await app.sets(workout))[entry.sets.length - 1].done!.reps, 7);
    expect(app.session.current!.entry.id, isNot(entry.id), reason: 'the next exercise');
  });

  testWidgets('the classic list logs with the same commands', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    await app.tap(find.byTooltip(app.t('menu')));
    await app.tapText(app.state.s.ss('modeClassic'));
    await app.tap(find.byTooltip(app.t('close')).last);
    expect(app.device.prefs[logModePref], 'classic');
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
    await app.tap(find.byKey(const Key('skip')));
    expect((await app.sets(workout))[2].skipped, isTrue);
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
      await app.tap(find.byKey(const Key('rpe-pill')));
      await app.tap(find.byKey(const Key('rpe-8')));
      await app.tap(find.byKey(const Key('done')));
      expect(find.byKey(const Key('rest-plus')), findsOneWidget);
      await app.tap(find.byKey(const Key('exercise-title')));
      await app.tap(find.byTooltip(app.t('close')).last);
      await app.tap(find.byKey(const Key('rest-skip')));
      await app.tap(find.byKey(const Key('prescribed')));
      await app.tap(find.byTooltip(app.t('close')).last);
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

      check(['reps-row', 'done', 'skip']);
      for (final button in find.byType(StepButton).evaluate()) {
        final box = tester.getSize(find.byWidget(button.widget));
        expect(box.shortestSide, greaterThanOrEqualTo(Targets.gym));
      }
      await app.tap(find.byKey(const Key('done')));
      check(['reps-row', 'rest-plus', 'rest-skip', 'done', 'skip']);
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
