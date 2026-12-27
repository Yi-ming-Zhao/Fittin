// The session on the real core: what each menu does to the workout, the offer for the
// remaining sets, the rest timer, putting a workout away and taking it back.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/session/card_stack.dart';
import 'package:fittin/widgets/finder_strings.dart';
import 'package:fittin/widgets/set_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  /// The program started, its next day opened in the session.
  Future<String> openDay() async {
    await startProgram();
    await tap(find.byKey(const Key('start-day')));
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
    return (await tester.runAsync(core.home))!.open.single.id;
  }

  Future<WorkoutView> read(String workout) async =>
      (await tester.runAsync(() => core.workout(workout)))!;

  Future<void> choose(EntryView entry, String item) async {
    await exerciseMenu(entry.exercise.name);
    await tapText(t(item));
  }

  Future<void> writeNote(String text) async {
    await tester.enterText(find.byType(TextField).last, text);
    await tapText(t('saveNote'));
  }

  /// The number on the weight row of the panel, typed on the pad.
  Future<void> typeWeight(String digits) async {
    await tap(find.byKey(const Key('weight-row')));
    await pad(digits);
  }
}

void main() {
  testWidgets('the menu of an exercise: add a set, note, skip, bring back, move, swap', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    var view = await app.read(workout);
    final first = view.entries.first;

    await app.choose(first, 'addSet');
    view = await app.read(workout);
    expect(view.entries.first.sets, hasLength(first.sets.length + 1));

    await app.choose(first, 'addNote');
    await app.writeNote('belt on');
    view = await app.read(workout);
    expect(view.entries.first.note, 'belt on');

    await app.choose(first, 'skipEx');
    view = await app.read(workout);
    expect(view.entries.first.skipped, isTrue);
    expect(view.entries.first.sets.every((set) => set.done == null), isTrue);
    await app.choose(first, 'unskipEx');
    view = await app.read(workout);
    expect(view.entries.first.skipped, isFalse, reason: 'nothing is lost by a skip');

    await app.choose(first, 'moveDown');
    view = await app.read(workout);
    expect(view.entries[1].id, first.id);
    await app.choose(first, 'moveUp');
    view = await app.read(workout);
    expect(view.entries.first.id, first.id);

    // Dragged by its handle below the next one, in the list of exercises.
    await app.tap(find.byKey(const Key('exercise-title')));
    final handle = tester.getCenter(find.byKey(Key('drag-${first.id}')));
    final drag = await tester.startGesture(handle);
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, 9));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await drag.up();
    await app.settle();
    view = await app.read(workout);
    expect(view.entries[1].id, first.id);
    await app.tap(find.byTooltip(app.t('close')).last);
    await app.choose(first, 'moveUp');

    // Swap for an exercise typed by name: the open sets move to it, weights cleared.
    await app.choose(first, 'swapEx');
    await app.searchExercise('Tyre flip on sand');
    await app.tap(find.text(app.state.s.fs('addIt')));
    view = await app.read(workout);
    final swapped = view.entries.firstWhere((entry) => entry.swappedFrom != null);
    expect(swapped.exercise.name, 'Tyre flip on sand');
    expect(swapped.swappedFrom!.id, first.exercise.id);
    expect(swapped.sets.where((set) => set.done == null), isNotEmpty);
  });

  testWidgets('the menu of a set: add one after, note, not done, remove', (tester) async {
    final app = await Harness.start(tester, language: 'zh', size: phones['320x640']!);
    final workout = await app.openDay();
    var view = await app.read(workout);
    final sets = view.entries.first.sets.length;

    await app.more('add');
    view = await app.read(workout);
    expect(view.entries.first.sets, hasLength(sets + 1));

    // The added set is the current one now, as in the design.
    await app.more('note');
    await app.writeNote('慢一点');
    view = await app.read(workout);
    final added = view.entries.first.sets[1];
    expect(added.note, '慢一点');

    // Added after a warm-up it is one too; the lifter says what it is.
    expect(added.role, const RoleWarmup());
    await app.more('role');
    expect((await app.read(workout)).entries.first.sets[1].role, const RoleWork());
    await app.more('role');
    expect((await app.read(workout)).entries.first.sets[1].role, const RoleWarmup());

    // Recorded, then picked again and marked as not done: blank again, nothing invented.
    await app.tap(find.byKey(const Key('done')));
    final recorded = (await app.read(workout)).entries.first.sets[1];
    expect(recorded.id, added.id);
    expect(recorded.done, isNotNull);
    await app.swipe(SwipeDirection.right);
    await app.more('clear');
    view = await app.read(workout);
    expect(view.entries.first.sets[1].done, isNull);

    await app.more('clear');
    view = await app.read(workout);
    expect(view.entries.first.sets, hasLength(sets));
  });

  testWidgets('a new weight for a set offers the same for the remaining sets like it', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    var view = await app.read(workout);
    final entry = view.entries.first;
    final work = entry.sets.firstWhere((set) => set.role is RoleWork);
    expect(work.sameAfter, isNotEmpty, reason: 'GZCLP has more than one set like the first');
    for (var i = 0; i < entry.sets.indexOf(work); i++) {
      await app.swipe(SwipeDirection.left);
    }
    await app.typeWeight('80');
    expect(find.text(app.state.s.sn('offerShort', work.sameAfter.length)), findsOneWidget);
    await app.tapText(app.t('changeThem'));
    view = await app.read(workout);
    for (final id in [work.id, ...work.sameAfter]) {
      final set = view.entries.first.sets.firstWhere((set) => set.id == id);
      expect(set.aimWeight, kg(80), reason: id);
      expect(set.done, isNull, reason: 'a changed aim records nothing');
    }
  });

  testWidgets('the rest counts up from the last set, also outside the session', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    expect(app.state.rest, isNull);
    expect(find.byKey(const Key('rest')), findsNothing);
    await app.tap(find.byKey(const Key('done')));
    final set = (await app.read(workout)).entries.first.sets.first;
    final rest = app.state.rest!;
    expect((rest.set, rest.since), (set.id, set.doneAt), reason: 'the time is that of the core');
    expect(find.byKey(const Key('rest')), findsOneWidget);
    expect(find.text(app.state.s.ss('restOf', {'time': '1:00'})), findsOneWidget);

    // Leave the session, come back: the same rest goes on.
    await app.tap(find.byTooltip(app.t('back')).last);
    expect(find.byKey(const Key('continue-workout')), findsOneWidget, reason: screenText());
    expect(app.state.rest, rest);
    await app.tap(find.byKey(const Key('continue-workout')));
    expect(find.byKey(const Key('rest')), findsOneWidget, reason: screenText());

    // The next set starts it again; nothing has to be closed.
    await app.tap(find.byKey(const Key('done')));
    expect(app.state.rest!.set, isNot(rest.set));
    // Undone, the set before it counts again.
    await app.tap(find.byKey(const Key('dock-undo')));
    expect(app.state.rest, rest);
    await app.tap(find.byKey(const Key('dock-undo')));
    expect(app.state.rest, isNull);
  });

  testWidgets('the end of the planned rest sounds once, also when Today is open', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    Duration left() =>
        Duration(milliseconds: (app.state.rest!.end! - app.state.nowMs()).ceil() + 50);
    await app.tap(find.byTooltip(app.t('back')).last);
    expect(find.byKey(const Key('continue-workout')), findsOneWidget);
    expect((app.device.beeps, app.device.vibrations), (0, 0));
    await tester.pump(left());
    expect((app.device.beeps, app.device.vibrations), (1, 1));
    // It goes on counting, and says it only once.
    expect(app.state.rest, isNotNull);
    await tester.pump(const Duration(seconds: 90));
    expect((app.device.beeps, app.device.vibrations), (1, 1), reason: 'once');

    // Without sound, the next one only vibrates.
    app.setClock();
    await app.tap(find.byKey(const Key('continue-workout')));
    await app.tap(find.byKey(const Key('done')));
    await app.tap(find.byKey(const Key('rest')));
    await app.tap(find.byKey(const Key('rest-sound')));
    await app.tap(find.byTooltip(app.t('close')).last);
    await tester.pump(left());
    expect((app.device.beeps, app.device.vibrations), (1, 2));
  });

  testWidgets('the rest sheet: longer, shorter, always, and a new start', (tester) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    var view = await app.read(workout);
    final entry = view.entries.first;
    final planned = entry.restSeconds!;
    app.session.pick(entry.sets.firstWhere((set) => set.role is RoleWork).id);
    await app.settle();
    await app.tap(find.byKey(const Key('done')));
    Future<void> sheet(List<String> keys) async {
      await app.tap(find.byKey(const Key('rest')));
      for (final key in keys) {
        await app.tap(find.byKey(Key(key)));
      }
      await app.tap(find.byTooltip(app.t('close')).last);
      view = await app.read(workout);
    }

    final undo = (await app.read(workout)).undo;
    await sheet([]);
    expect(view.undo, undo, reason: 'nothing was changed');
    await sheet(['rest-more', 'rest-more']);
    expect(view.entries.first.restSeconds, planned + 30);
    expect(app.state.rest!.planned, planned + 30);
    await sheet(['rest-120', 'rest-less']);
    expect((view.entries.first.restSeconds, view.entries.first.ownRest), (105, null));
    await sheet(['rest-240', 'rest-always']);
    expect((view.entries.first.restSeconds, view.entries.first.ownRest), (240, 240));
    await sheet(['rest-always']);
    expect((view.entries.first.restSeconds, view.entries.first.ownRest), (240, null));

    // From now: only for this set.
    await tester.pump(const Duration(seconds: 40));
    final before = app.state.rest!;
    await sheet(['rest-again']);
    expect(app.state.rest!.set, before.set);
    expect(app.state.rest!.since, greaterThan(before.since + 39000));
    await app.tap(find.byKey(const Key('done')));
    view = await app.read(workout);
    expect(app.state.rest!.since, view.rest!.since);
  });

  testWidgets('a rest is in one colour until it is over, then in the other, with other words', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    final theme = app.state.design.theme;
    Color ink() => tester
        .widget<BigNum>(
          find.descendant(of: find.byKey(const Key('rest')), matching: find.byType(BigNum)),
        )
        .color!;
    expect(ink(), theme.restWithin);
    final left = app.state.rest!.end! - app.state.nowMs();
    await tester.pump(Duration(milliseconds: left.ceil() + 20));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(ink(), theme.restOver);
    expect(find.textContaining(RegExp(r'^\+0:0[4-6]$')), findsOneWidget, reason: screenText());
    expect(find.text(app.state.s.ss('restOf', {'time': '1:00'})), findsNothing);
    // A workout left open is not a rest.
    await tester.pump(const Duration(hours: 2));
    expect(app.state.rest, isNull);
  });

  testWidgets('a discarded workout can be taken back at once, or later from Discarded', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tapText(app.t('discardWorkout'));
    await app.tapText(app.t('discardWorkout'));
    expect((await app.read(workout)).status, const StatusDiscarded());
    expect(find.text(app.t('discardedSnack')), findsWidgets, reason: screenText());

    await app.tap(find.descendant(of: find.byType(Toast), matching: find.text(app.t('undo'))).last);
    final back = await app.read(workout);
    expect(back.status, const StatusOpen());
    expect(back.entries.first.sets.first.done, isNotNull, reason: 'the recorded set is kept');

    // Discarded again; restored from Discarded it opens in the session.
    await app.tap(find.byKey(const Key('continue-workout')));
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tapText(app.t('discardWorkout'));
    await app.tapText(app.t('discardWorkout'));
    await app.openPutAway();
    await app.tapText(app.t('restore'));
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
    expect((await app.read(workout)).status, const StatusOpen());
  });

  testWidgets('an exercise of its own: typed, added with one set, recorded without a weight', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.tap(find.byKey(const Key('free-training')));
    final workout = (await tester.runAsync(app.core.home))!.open.single.id;
    await app.tap(find.byKey(const Key('add-exercise')));
    await app.searchExercise('Rope climb in socks');
    await app.tap(find.text(app.state.s.fs('addIt')));
    var view = await app.read(workout);
    expect(view.entries.single.exercise.name, 'Rope climb in socks');
    expect(view.entries.single.sets, hasLength(1));

    // Without reps the button asks for them; no number is made up.
    expect(find.text(app.state.s.ss('enterReps')), findsOneWidget);
    await app.tap(find.byKey(const Key('done')));
    view = await app.read(workout);
    expect(view.entries.single.sets.single.done, isNull);
    await app.pad('12', done: app.state.s.ss('logSetShort'));
    view = await app.read(workout);
    final done = view.entries.single.sets.single.done;
    expect(done, isNotNull, reason: screenText());
    expect(done!.reps, 12);
    expect(done.weight, isNull);
    expect(done.rpe, isNull);
  });
}
