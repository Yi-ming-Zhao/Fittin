// The session on the real core: what each menu does to the workout, the offer for the
// remaining sets, the rest timer, putting a workout away and taking it back.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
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

  Future<void> exerciseMenu(EntryView entry, String item) async {
    await tap(find.byTooltip(t('exOptions', {'name': entry.exercise.name})).first);
    await tapText(t(item));
  }

  Future<void> setMenu(String item) async {
    await tap(find.byTooltip(t('setOptions')));
    await tapText(t(item));
  }

  Future<void> writeNote(String text) async {
    await tester.enterText(find.byType(TextField).last, text);
    await tapText(t('saveNote'));
  }

  /// The number on the weight row of the panel, typed on the pad.
  Future<void> typeWeight(String digits) async {
    final row = find.descendant(
      of: find.byKey(const Key('weight-row')),
      matching: find.byType(InkWell),
    );
    await tap(row.at(1));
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

    await app.exerciseMenu(first, 'addSet');
    view = await app.read(workout);
    expect(view.entries.first.sets, hasLength(first.sets.length + 1));

    await app.exerciseMenu(first, 'addNote');
    await app.writeNote('belt on');
    view = await app.read(workout);
    expect(view.entries.first.note, 'belt on');

    await app.exerciseMenu(first, 'skipEx');
    view = await app.read(workout);
    expect(view.entries.first.skipped, isTrue);
    expect(view.entries.first.sets.every((set) => set.done == null), isTrue);
    await app.exerciseMenu(first, 'unskipEx');
    view = await app.read(workout);
    expect(view.entries.first.skipped, isFalse, reason: 'nothing is lost by a skip');

    await app.exerciseMenu(first, 'moveDown');
    view = await app.read(workout);
    expect(view.entries[1].id, first.id);
    await app.exerciseMenu(first, 'moveUp');
    view = await app.read(workout);
    expect(view.entries.first.id, first.id);

    // Swap for an exercise typed by name: the open sets move to it, weights cleared.
    await app.exerciseMenu(first, 'swapEx');
    await tester.enterText(find.byKey(const Key('exercise-search')), 'Safety bar squat');
    await app.settle();
    await app.tapText(app.t('newExercise', {'name': 'Safety bar squat'}));
    view = await app.read(workout);
    final swapped = view.entries.firstWhere((entry) => entry.swappedFrom != null);
    expect(swapped.exercise.name, 'Safety bar squat');
    expect(swapped.swappedFrom!.id, first.exercise.id);
    expect(swapped.sets.where((set) => set.done == null), isNotEmpty);
  });

  testWidgets('the menu of a set: add one after, note, not done, remove', (tester) async {
    final app = await Harness.start(tester, language: 'zh', size: phones['320x640']!);
    final workout = await app.openDay();
    var view = await app.read(workout);
    final sets = view.entries.first.sets.length;

    await app.setMenu('addSetAfter');
    view = await app.read(workout);
    expect(view.entries.first.sets, hasLength(sets + 1));

    // The added set is the current one now, as in the design.
    await app.setMenu('addSetNote');
    await app.writeNote('慢一点');
    view = await app.read(workout);
    final added = view.entries.first.sets[1];
    expect(added.note, '慢一点');

    // Recorded, then picked again and marked as not done: blank again, nothing invented.
    await app.tap(find.byKey(const Key('done')));
    final recorded = (await app.read(workout)).entries.first.sets[1];
    expect(recorded.id, added.id);
    expect(recorded.done, isNotNull);
    await app.tap(find.byKey(Key('set-row-${recorded.id}')));
    await app.setMenu('markNotDone');
    view = await app.read(workout);
    expect(view.entries.first.sets[1].done, isNull);

    await app.setMenu('removeSet');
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
    await app.tap(find.byKey(Key('set-row-${work.id}')));
    await app.typeWeight('80');
    expect(find.text(app.state.s.n('offer', work.sameAfter.length)), findsOneWidget);
    await app.tapText(app.t('changeThem'));
    view = await app.read(workout);
    for (final id in [work.id, ...work.sameAfter]) {
      final set = view.entries.first.sets.firstWhere((set) => set.id == id);
      expect(set.aimWeight, kg(80), reason: id);
      expect(set.done, isNull, reason: 'a changed aim records nothing');
    }
  });

  testWidgets('the rest timer goes on when the session is left, and +30 s and Skip work', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    expect(find.byKey(const Key('rest')), findsOneWidget);
    final rest = app.state.rest!;

    await app.tap(find.text(app.t('plus30')));
    expect(app.state.rest!.end, greaterThanOrEqualTo(rest.end + 29000));

    // Leave the session, come back: the same rest is still running.
    await app.tap(find.byTooltip(app.t('back')).last);
    expect(find.byKey(const Key('continue-workout')), findsOneWidget, reason: screenText());
    expect(app.state.rest, isNotNull);
    await app.tap(find.byKey(const Key('continue-workout')));
    expect(find.byKey(const Key('rest')), findsOneWidget, reason: screenText());

    await app.tap(find.text(app.t('skip')));
    expect(app.state.rest, isNull);
    expect(find.byKey(const Key('rest')), findsNothing);
  });

  testWidgets('the end of a rest beeps once, also when Today is open', (tester) async {
    final app = await Harness.start(tester);
    await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    final rest = app.state.rest!;
    await app.tap(find.byTooltip(app.t('back')).last);
    expect(find.byKey(const Key('continue-workout')), findsOneWidget);
    expect(app.device.beeps, 0);
    await tester.pump(Duration(seconds: rest.seconds + 1));
    expect(app.device.beeps, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(app.device.beeps, 1, reason: 'once');
  });

  testWidgets('a discarded workout can be taken back at once, or later from Discarded', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    final workout = await app.openDay();
    await app.tap(find.byKey(const Key('done')));
    await app.tap(find.byTooltip(app.t('menu')));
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
    await app.tap(find.byTooltip(app.t('menu')));
    await app.tapText(app.t('discardWorkout'));
    await app.tapText(app.t('discardWorkout'));
    await app.tapText(app.t('discarded'));
    await app.tapText(app.t('restore'));
    expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
    expect((await app.read(workout)).status, const StatusOpen());
  });

  testWidgets('an exercise of its own: typed, added with one set, recorded without a weight', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.tapText(app.t('emptyWorkout'));
    final workout = (await tester.runAsync(app.core.home))!.open.single.id;
    await app.tapText(app.t('addExercise'));
    await tester.enterText(find.byKey(const Key('exercise-search')), 'Plank');
    await app.settle();
    await app.tapText(app.t('newExercise', {'name': 'Plank'}));
    var view = await app.read(workout);
    expect(view.entries.single.exercise.name, 'Plank');
    expect(view.entries.single.sets, hasLength(1));

    // Done with no reps asks for them; no number is made up.
    await app.tap(find.byKey(const Key('done')));
    view = await app.read(workout);
    expect(view.entries.single.sets.single.done, isNull);
    await app.pad('12');
    view = await app.read(workout);
    final done = view.entries.single.sets.single.done;
    expect(done, isNotNull, reason: screenText());
    expect(done!.reps, 12);
    expect(done.weight, isNull);
    expect(done.rpe, isNull);
  });
}
