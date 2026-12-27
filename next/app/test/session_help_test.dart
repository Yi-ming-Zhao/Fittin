// What helps at the bar, on the real core: the rest stopped, ended and started by hand and
// on the lock screen, the last set repeated, the plates to change, a question about a slip
// of the finger, and an effort rated before its target is seen.
@TestOn('vm')
library;

import 'dart:async';

import 'package:fittin/app/strings.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/session/plates_sheet.dart';
import 'package:fittin/widgets/set_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  Future<String> openDay() async {
    await startProgram(max: 100);
    await tap(find.byKey(const Key('start-day')));
    return (await tester.runAsync(core.home))!.open.single.id;
  }

  /// The work sets of the first exercise; the first of them is current.
  Future<List<SetView>> toWork() async {
    final sets = session.view!.entries.first.sets.where((set) => set.role is RoleWork).toList();
    session.pick(sets.first.id);
    await settle();
    return sets;
  }

  SetView set(String id) =>
      session.view!.entries.expand((entry) => entry.sets).firstWhere((set) => set.id == id);

  Future<void> key(String key) => tap(find.byKey(Key(key)));

  Future<void> close() => tap(find.byTooltip(t('close')).last);

  /// A switch in the sheet behind the dock's More.
  Future<void> habit(String name) async {
    await key('dock-more');
    await key(name);
    await close();
  }

  String text(String key) => tester
      .widget<Text>(
        find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text), matchRoot: true),
      )
      .data!;
}

void main() {
  testWidgets('a rest is paused, goes on, ends, and starts again by hand', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.key('done');
    await tester.pump(const Duration(seconds: 20));
    await app.key('rest');
    await app.key('rest-pause');
    final stood = app.state.rest!.secondsAt(app.state.nowMs());
    await tester.pump(const Duration(minutes: 5));
    expect(app.state.rest!.secondsAt(app.state.nowMs()), stood);
    expect(app.device.beeps, 0, reason: 'a rest that stands still is never over');
    expect(find.text(app.state.s.ss('restPaused')), findsWidgets);
    // The app was closed: it still stands.
    expect((app.device.prefs['restFrom']! as Map)['paused'], isNotNull);
    await app.key('rest-pause');
    await tester.pump(const Duration(seconds: 10));
    expect(app.state.rest!.secondsAt(app.state.nowMs()), inInclusiveRange(stood + 10, stood + 13));

    await app.key('rest-end');
    expect(app.state.rest, null);
    expect(find.byKey(const Key('rest')), findsNothing);
    // Other changes of the workout do not bring it back.
    await app.key('dock-more');
    await app.close();
    await tester.runAsync(() async {});
    expect(app.state.rest, null);
    await app.key('rest-start');
    expect(app.state.rest!.secondsAt(app.state.nowMs()), lessThan(3));
    // The next set has its own rest.
    await app.key('done');
    expect(app.state.rest!.paused, false);
  });

  testWidgets('without automatic rest the lifter starts it; the screen may go dark', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    expect(app.device.awake, true);
    await app.key('dock-more');
    await app.key('keep-awake');
    await app.key('auto-rest');
    await app.close();
    expect(app.device.awake, false);
    await app.key('done');
    expect(app.state.rest, null);
    expect(find.byKey(const Key('rest-start')), findsOneWidget);
    await app.key('rest-start');
    expect(find.byKey(const Key('rest')), findsOneWidget);
    // It is counted on every screen, as any other, and goes on when the switch is on again.
    await app.habit('auto-rest');
    expect(app.state.rest, isNotNull);
    expect((app.device.prefs['autoRest'], app.device.prefs['keepAwake']), (true, false));
  });

  testWidgets('the lock screen counts the rest up, with the next set, only when asked for', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final sets = await app.toWork();
    await app.key('done');
    expect((app.device.notice, app.device.restAsked), (null, 0));

    await app.key('rest');
    app.device.allowsRest = false;
    await app.key('rest-outside');
    expect((app.device.notice, app.device.restAsked), (null, 1));
    expect(app.state.restOnLockScreen, false);
    app.device.allowsRest = true;
    await app.key('rest-outside');
    final notice = app.device.notice!;
    final rest = app.state.rest!;
    expect(notice.since, rest.since.round());
    expect(notice.end, rest.end!.round());
    expect(notice.text.replaceAll('\u00a0', ' '), 'Next: 85 kg × ${sets[1].aimReps ?? '5+'}');
    expect(notice.color, isNot(notice.overColor));
    // Paused there is nothing to count.
    await app.key('rest-pause');
    expect(app.device.notice, null);
    await app.key('rest-pause');
    expect(app.device.notice, isNotNull);
    await app.close();

    // Another set, another rest; and nothing is left when the workout is put away.
    await app.key('done');
    expect(app.device.notice!.since, greaterThan(notice.since));
    unawaited(app.session.send((_) => [const ChangeDiscard()]));
    await app.settle();
    expect(app.device.notice, null);
  });

  testWidgets('the last set is repeated with one tap when the lifter left the plan', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final sets = await app.toWork();
    expect(find.byKey(const Key('same-as-last')), findsNothing);
    await app.key('weight-row');
    await app.pad('80');
    await app.key('done');
    await app.key('same-as-last');
    // Filled in, not logged; then there is nothing left to repeat.
    final next = app.set(sets[1].id);
    expect((next.aimWeight, next.done), (const Weight(value: 80, unit: WeightUnitKg()), null));
    expect(find.byKey(const Key('same-as-last')), findsNothing);
    // As planned again: a plan that goes up is not asked about.
    await app.key('done');
    expect(app.set(sets[1].id).done!.weight!.value, 80);
  });

  testWidgets('the target RPE waits until the set is rated', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram(id: 'tsa');
    await app.key('start-day');
    SetView? rated;
    for (final entry in app.session.view!.entries) {
      for (final set in entry.sets) {
        if (set.role is RoleWork && set.planned?.rpe != null) rated ??= set;
      }
    }
    app.session.pick(rated!.id);
    await app.settle();
    final target = '@${rated.planned!.rpe!.toStringAsFixed(rated.planned!.rpe! % 1 == 0 ? 0 : 1)}';
    Finder plan(String what) => find.descendant(
      of: find.byKey(const Key('prescribed')),
      matching: find.textContaining(what),
    );
    expect(plan(target), findsOneWidget, reason: screenText());
    await app.habit('rate-first');
    expect(plan(target), findsNothing);
    expect(plan('@—'), findsOneWidget);
    await app.rate(7);
    expect(plan(target), findsOneWidget);
    expect(app.text('rpe-meaning'), 'You 7, planned ${target.substring(1)}');
  });

  testWidgets('a typed weight far above the last sets is asked about once', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final sets = await app.toWork();
    await app.key('done');
    final second = sets[1].id;
    await app.key('weight-row');
    await app.pad('875');
    expect(
      find.textContaining(RegExp(r'^875\s*kg is 10\.3 times your last 85\s*kg\.$')),
      findsOneWidget,
      reason: screenText(),
    );
    expect(app.set(second).aimWeight!.value, 85);
    // Typing on takes the question away.
    await app.tap(
      find.byTooltip(app.t('delete')).hitTestable().evaluate().isEmpty
          ? find.bySemanticsLabel(app.t('delete')).last
          : find.byTooltip(app.t('delete')).last,
    );
    expect(find.byKey(const Key('pad-instead')), findsNothing);
    await app.pad('5');
    await app.key('pad-instead');
    expect(app.set(second).aimWeight!.value, 87.5);
    // Kept when it is meant.
    await app.key('weight-row');
    await app.pad('150');
    expect(find.text(app.state.s.ss('padChange')), findsOneWidget);
    await app.key('pad-keep');
    expect(app.set(second).aimWeight!.value, 150);
    // What the lifter then logs is not asked about.
    await app.key('done');
    expect(app.set(second).done!.weight!.value, 150);
  });

  testWidgets('a tap on the bar shows its plates and what changes since the last set', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final sets = await app.toWork();
    app.session.pick(sets[1].id);
    await app.settle();
    await app.key('drawing');
    expect(app.text('plate-changes'), 'No change');
    await app.close();
    await app.key('weight-row');
    await app.pad('100');
    await app.key('drawing');
    // From 85 (25 + 5 + 2.5 a side) to 100 (25 + 15).
    expect(app.text('plate-changes'), 'Per side: take off 5 + 2.5, add 15');
  });

  test('plate changes are said in both languages', () {
    PlateChange plate(double weight, int count) => PlateChange(
      plate: Weight(value: weight, unit: const WeightUnitKg()),
      count: count,
    );
    final changes = [plate(15, -1), plate(20, 2)];
    String say(String language, {bool both = true}) =>
        plateChangeText(Strings(language), changes, bothSides: both);
    expect(say('en'), 'Per side: take off 15, add 2 × 20');
    expect(say('zh'), '每侧：取下 15，装上 2 × 20');
    expect(say('en', both: false), 'take off 15, add 2 × 20');
    expect(plateChangeText(Strings('zh'), const [], bothSides: true), '不用换片');
  });

  testWidgets('another exercise begins without a weight, and is not logged without one', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.toWork();
    await app.more('replace');
    await app.searchExercise('dumbbell row');
    await app.tapText('One-Arm Dumbbell Row');
    final entry = app.session.view!.entries.first;
    expect(entry.exercise.name, 'One-Arm Dumbbell Row');
    // An unknown weight is not bodyweight.
    expect(find.textContaining('BW'), findsNothing);
    expect(entry.sets.map((set) => set.aimWeight).nonNulls, isEmpty);
    await app.key('enter-weight');
    // Asked for, not made up.
    expect(find.text(app.t('padWeight')), findsOneWidget);
    await app.pad('30');
    expect(app.session.view!.entries.first.sets.where((set) => set.done != null), isEmpty);
    await app.key('done');
    final done = app.session.view!.entries.first.sets.map((set) => set.done).nonNulls.single;
    expect(done.weight!.value, 30);
  });

  testWidgets('an exercise goes over to pounds on the pad, with the sets that are left', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final sets = await app.toWork();
    await app.key('weight-row');
    await app.tap(find.descendant(of: find.byType(NumberPad), matching: find.text('lb')));
    await app.pad('185');
    await app.tapText(app.t('changeThem'));
    const pounds = Weight(value: 185, unit: WeightUnitLbs());
    // The last set, as many as possible, has a plan of its own.
    expect([for (final set in sets.take(2)) app.set(set.id).aimWeight], everyElement(pounds));
    expect(find.textContaining('lb'), findsWidgets);
    await app.key('done');
    expect(app.set(sets.first.id).done!.weight, pounds);
  });

  testWidgets('a double tap starts one workout; another one can be open beside it', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram(max: 100);
    final start = find.byKey(const Key('start-day'));
    await app.show(start);
    await tester.ensureVisible(start);
    await tester.pump();
    final at = tester.getCenter(start);
    await tester.tapAt(at);
    await tester.tapAt(at);
    await app.settle();
    expect((await tester.runAsync(app.core.home))!.open, hasLength(1));
    app.state.navigator.currentState!.popUntil((route) => route.isFirst);
    await app.settle();
    await app.startEmpty();
    // Each keeps its own place: neither puts the other away.
    final open = (await tester.runAsync(app.core.home))!.open;
    expect(open, hasLength(2));
    expect(open.map((card) => card.id).toSet(), hasLength(2));
  });

  testWidgets('a new five-rep max says what it is for', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    expect(find.textContaining('A test:'), findsNothing);
    // Three stages missed, one after the other.
    for (var i = 0; i < 3; i++) {
      final view = app.session.view!;
      final work = view.entries.first.sets.where((set) => set.role is RoleWork);
      await tester.runAsync(
        () => app.core.command(
          workout: view.id,
          id: 'miss$i',
          changes: [
            for (final set in work)
              ChangeRecord(
                set: set.id,
                done: DoneSet(weight: set.aimWeight, reps: 1),
              ),
            const ChangeFinish(),
          ],
        ),
      );
      await tester.runAsync(() => app.core.startWorkout(id: 'again$i', day: 0));
      app.state.navigator.currentState!.popUntil((route) => route.isFirst);
      unawaited(app.state.refreshHome());
      await app.settle();
      await app.key('continue-workout');
    }
    expect(find.textContaining('goes on from 85% of it'), findsOneWidget, reason: screenText());
  });

  testWidgets('the setup of an exercise is noted once and stands under its name', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    final entry = app.session.view!.entries.first;
    Finder line() => find.text('Rack 14, seat 4');
    expect(line(), findsNothing);
    await app.key('dock-more');
    await app.tapText(app.state.s.ss('setup'));
    await tester.enterText(find.byType(TextField), ' Rack 14, seat 4 ');
    await app.tapText(app.state.s.ss('setupSave'));
    expect(line(), findsOneWidget);
    // The next workout knows it.
    app.session.send((_) => [const ChangeDiscard()]).ignore();
    await app.settle();
    final next = await tester.runAsync(() => app.core.startWorkout(id: 'next', day: 0));
    final same = next!.entries.firstWhere((one) => one.exercise.id == entry.exercise.id);
    expect(same.setup, 'Rack 14, seat 4');
  });

  for (final phone in ['320x640', '390x844']) {
    testWidgets('too many plates for the bar are marked on the card and explained: $phone', (
      tester,
    ) async {
      final small = phone == '320x640';
      if (small) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      final app = await Harness.start(tester, size: phones[phone]!);
      await app.openDay();
      // More pairs than any bar holds.
      await tester.runAsync(() async {
        final gym = (await app.core.gyms()).first;
        final form = gym.form;
        await app.core.saveGym(
          gym.id,
          GymForm(
            name: form.name,
            collarEach: form.collarEach,
            bars: form.bars,
            mainBar: form.mainBar,
            plates: const [PlatePairs(plate: Weight(value: 20, unit: WeightUnitKg()), pairs: 30)],
            dumbbells: form.dumbbells,
            kettlebells: form.kettlebells,
          ),
        );
      });
      await app.toWork();
      final mark = find.byKey(const Key('too-many-plates'));
      await app.key('weight-row');
      await app.pad('820');
      expect(mark, findsNothing);
      await app.key('weight-row');
      await app.pad('860');
      expect(mark, findsOneWidget);
      // There the bar has no room, so the warning is said in words.
      if (small) return expect(find.byKey(const Key('drawing')), findsNothing);
      await app.key('drawing');
      expect(find.byKey(const Key('plates-too-many')), findsOneWidget);
    });
  }

  for (final language in ['en', 'zh']) {
    testWidgets('all of it fits at 320×640 with text at 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: phones['320x640']!);
      await app.openDay();
      final sets = await app.toWork();
      await app.key('weight-row');
      await app.pad('80');
      await app.key('done');
      expect(find.byKey(const Key('same-as-last')), findsOneWidget);
      expect(tester.takeException(), null);
      await app.key('rest');
      for (final key in ['rest-pause', 'rest-again', 'rest-end']) {
        final box = tester.getSize(find.byKey(Key(key)));
        expect(box.height >= Targets.min && box.width >= Targets.min, true, reason: '$key $box');
      }
      await app.key('rest-end');
      expect(find.byKey(const Key('rest-start')), findsOneWidget);
      await app.key('weight-row');
      await app.pad('1025');
      expect(tester.getSize(find.byKey(const Key('pad-keep'))).height, Targets.gym);
      expect(tester.takeException(), null);
      await app.key('pad-keep');
      expect(app.set(sets[1].id).aimWeight!.value, 1025);
      await app.key('dock-more');
      await app.show(find.byKey(const Key('rate-first')));
      expect(tester.takeException(), null);
    });
  }
}
