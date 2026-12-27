// Choosing an exercise for the workout, on the real core: the groups before a search, a
// name of one's own, and that nothing typed is lost while a list is still being read.
// The finder itself is tested with the library, in settings_test.dart.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/widgets/exercise_finder.dart';
import 'package:fittin/widgets/finder_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Holds back the answers to [held] until it is let go.
class SlowChannel implements CoreChannel {
  SlowChannel(this._real, this._slow);

  final CoreChannel _real;
  final bool Function(Request request) _slow;
  Completer<void>? held = Completer();

  @override
  Future<Uint8List> send(Uint8List request) async {
    final answer = await _real.send(request);
    if (held != null && _slow(Request.bincodeDeserialize(request))) await held!.future;
    return answer;
  }

  @override
  Future<void> close() => _real.close();
}

extension on Harness {
  Finder get search => find.byKey(const Key('exercise-search'));

  /// The rows that are built, from the top.
  List<String> get rows => [
    for (final row in find.byType(ExerciseRow).evaluate()) (row.widget as ExerciseRow).card.id,
  ];
}

void main() {
  testWidgets('what is typed while the first list is still read is not lost', (tester) async {
    late SlowChannel slow;
    final app = await Harness.start(
      tester,
      wrap: (real) =>
          slow = SlowChannel(real, (request) => request is RequestExercises && request.query == ''),
    );
    await app.tap(find.byKey(const Key('free-training')));
    await tester.tap(find.byKey(const Key('add-exercise')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(app.rows, isEmpty, reason: 'the first list is not there yet');
    await tester.enterText(app.search, 'Tyre flip on sand');
    // The search is answered, and only then the list that was asked for before it.
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    slow.held!.complete();
    slow.held = null;
    await app.settle();
    expect(tester.widget<TextField>(app.search).controller!.text, 'Tyre flip on sand');
    expect(app.rows, isEmpty, reason: screenText());
    await app.tap(find.text(app.state.s.fs('addIt')));
    final id = (await tester.runAsync(app.core.home))!.open.single.id;
    final view = (await tester.runAsync(() => app.core.workout(id)))!;
    expect(view.entries.single.exercise.name, 'Tyre flip on sand');
  });

  testWidgets('for a swap the ones like it come first, then those done lately', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.finishDay();
    await app.tap(find.byKey(const Key('start-day')));
    final instead = app.session.view!.entries.first.exercise;
    await app.more('replace');
    final s = app.state.s;
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(find.text(s.fs('similar')), findsOneWidget, reason: screenText());
    expect(top(s.fs('similar')), lessThan(tester.getTopLeft(find.byType(ExerciseRow).first).dy));
    final like = (await tester.runAsync(() => app.core.choices(insteadOf: instead.id)))!.first;
    expect(like.group, const ChoiceGroupSimilar());
    expect(app.rows.take(3), like.exercises.take(3).map((card) => card.id));
    // The one that is replaced is not offered, also when it is searched.
    await app.searchExercise(instead.name);
    expect(app.rows, isNot(contains(instead.id)));
    expect(app.rows, isNotEmpty);
    await app.tap(find.byTooltip(app.t('back')));

    // To add one, those done lately come first.
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tapText(app.t('addExercise'));
    expect(find.text(s.fs('similar')), findsNothing);
    expect(find.text(s.fs('lately')), findsOneWidget, reason: screenText());
  });

  testWidgets('a name that is known is found, one that is not can be added', (tester) async {
    final app = await Harness.start(tester, language: 'zh', size: phones['320x640']!);
    await app.tap(find.byKey(const Key('free-training')));
    await app.tap(find.byKey(const Key('add-exercise')));
    await app.searchExercise('深蹲');
    expect(app.rows, contains('squat'));
    await app.show(find.byKey(const Key('add-own')));
    expect(find.byKey(const Key('add-own')), findsNothing, reason: 'there is one called so');
    await app.searchExercise('squa');
    expect(app.rows, contains('squat'));
    await app.show(find.byKey(const Key('add-own')));
    expect(find.byKey(const Key('add-own')), findsOneWidget);
    await app.searchExercise('squat');
    await app.tap(find.byKey(const Key('exercise-squat')));
    final entry = app.session.view!.entries.single;
    expect((entry.exercise.id, entry.sets.length), ('squat', 1));
  });
}
