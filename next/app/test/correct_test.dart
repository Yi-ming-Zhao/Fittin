// Correcting a set of a finished workout, on the real core: the lifter sees what the
// correction would change before it applies, and can keep the current loads.
@TestOn('vm')
library;

import 'package:fittin/app/format.dart';
import 'package:fittin/app/ids.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// The weights a day suggests, set by set.
List<String> loads(PlannedDay day) => [
  for (final slot in day.slots)
    for (final set in slot.sets) '${slot.exercise.name} ${targetWeight(set.target)?.value}',
];

void main() {
  /// History → the finished workout → the last set of its first weighted exercise, with
  /// its reps corrected to 1 on the pad. Answers that set.
  Future<SetView> correctLastSet(Harness app, WorkoutView finished) async {
    await app.openHistory();
    await app.tap(find.byKey(Key('workout-${finished.id}')));
    await app.show(find.text(app.t('tapToCorrect')));
    expect(find.text(app.t('tapToCorrect')), findsOneWidget, reason: screenText());
    final entry = finished.entries.firstWhere((entry) => entry.sets.last.aimWeight != null);
    final set = entry.sets.last;
    await app.tap(find.byKey(Key('set-${set.id}')));
    expect(find.text(app.t('correctTitle')), findsOneWidget, reason: screenText());
    expect(find.text(app.t('noChangeYet')), findsOneWidget, reason: 'nothing changed yet');
    // The number itself, in the middle of its row, opens the pad.
    await app.tap(find.byKey(const Key('correct-reps')));
    await app.pad('1');
    return set;
  }

  testWidgets('a correction shows what it would change, and can keep the loads', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    final finished = await app.finishDay();
    final dayBefore = await tester.runAsync(() => app.core.day(0));

    final set = await correctLastSet(app, finished);
    expect(find.byKey(const Key('would-change')), findsOneWidget, reason: screenText());
    expect(find.byKey(const Key('keep-loads')), findsOneWidget);
    await app.tap(find.byKey(const Key('keep-loads')));
    expect(find.text(app.t('corrected')), findsOneWidget, reason: screenText());

    final after = (await tester.runAsync(() => app.core.workout(finished.id)))!;
    final corrected = after.entries.expand((entry) => entry.sets).firstWhere((s) => s.id == set.id);
    expect(corrected.done!.reps, 1);
    // The record says which plan it was, and what it asked for where the set went another way.
    final program = after.program!;
    expect(
      find.text(app.state.s.su('fromPlan', {'program': program.name, 'version': 1})),
      findsOneWidget,
      reason: screenText(),
    );
    expect(otherPlanText(app.state.s, set), '', reason: 'done as planned at first');
    await app.show(find.text(otherPlanText(app.state.s, corrected)));
    expect(find.text(otherPlanText(app.state.s, corrected)), findsOneWidget);
    expect(corrected.done!.weight, set.done!.weight, reason: 'only the reps were changed');
    expect(after.status, const StatusFinished(), reason: 'the workout is not opened again');
    final dayAfter = (await tester.runAsync(() => app.core.day(0)))!;
    expect(loads(dayAfter), loads(dayBefore!), reason: 'the program keeps its loads');
  });

  testWidgets('applying a correction changes what the program does next', (tester) async {
    final app = await Harness.start(tester, language: 'zh', size: phones['320x640']!);
    await app.startProgram();
    final finished = await app.finishDay();
    final dayBefore = await tester.runAsync(() => app.core.day(0));

    final set = await correctLastSet(app, finished);
    expect(find.byKey(const Key('would-change')), findsOneWidget, reason: screenText());
    await app.tap(find.byKey(const Key('apply')));
    expect(find.text(app.t('corrected')), findsOneWidget, reason: screenText());

    final dayAfter = (await tester.runAsync(() => app.core.day(0)))!;
    expect(
      loads(dayAfter),
      isNot(loads(dayBefore!)),
      reason: 'the program follows the corrected set',
    );
    // The same correction again changes nothing more.
    final again = await tester.runAsync(
      () => app.core.preview(
        workout: finished.id,
        changes: [
          ChangeRecord(
            set: set.id,
            done: DoneSet(weight: set.done!.weight, reps: 1, rpe: set.done!.rpe),
          ),
        ],
      ),
    );
    expect(again, isEmpty);
  });

  testWidgets('a set left out can be logged as done, and the workout stays finished', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    // Finish the next day with nothing done but its first set.
    final finished = await tester.runAsync(() async {
      final run = (await app.core.home()).run!;
      final workout = await app.core.startWorkout(id: newId(), day: run.nextDay ?? 0);
      final first = workout.entries.first.sets.first;
      return app.core.command(
        workout: workout.id,
        id: newId(),
        changes: [
          ChangeRecord(
            set: first.id,
            done: DoneSet(weight: first.aimWeight, reps: first.aimReps ?? 5),
          ),
          const ChangeFinish(),
        ],
      );
    });
    await tester.runAsync(app.state.refreshHome);
    await app.settle();
    await app.openHistory();
    await app.tap(find.byKey(Key('workout-${finished!.id}')));
    final open = finished.entries.first.sets[1];
    expect(open.done, isNull);
    await app.tap(find.byKey(Key('set-${open.id}')));
    await app.tap(find.byKey(const Key('log-as-done')));
    expect(find.byKey(const Key('apply')), findsOneWidget, reason: screenText());
    await app.tap(find.byKey(const Key('apply')));
    final after = (await tester.runAsync(() => app.core.workout(finished.id)))!;
    final logged = after.entries.first.sets[1].done;
    expect(logged, isNotNull);
    expect(logged!.rpe, isNull, reason: 'a blank RPE stays blank');
    expect(after.status, const StatusFinished());
  });
}
