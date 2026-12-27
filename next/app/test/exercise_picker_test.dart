// Choosing an exercise, on the real core: the groups before a search, the search, the
// filters, and that nothing typed is lost while a list is still being read.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/widgets/set_strings.dart';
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

  List<String> get names => [
    for (final row in find.byWidgetPredicate((w) => '${w.key}'.startsWith("[<'pick-")).evaluate())
      '${row.widget.key}'.replaceAll(RegExp(r"^\[<'pick-|'>\]$"), ''),
  ];
}

void main() {
  testWidgets('what is typed while the first list is still read is not lost', (tester) async {
    late SlowChannel slow;
    final app = await Harness.start(
      tester,
      wrap: (real) => slow = SlowChannel(real, (request) => request is RequestChoices),
    );
    await app.tap(find.byKey(const Key('free-training')));
    await tester.tap(find.byKey(const Key('add-exercise')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Skeleton), findsWidgets, reason: 'the first list is not there yet');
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
    expect(app.names, ['new'], reason: screenText());
    await app.tap(find.byKey(const Key('pick-new')));
    final id = (await tester.runAsync(app.core.home))!.open.single.id;
    final view = (await tester.runAsync(() => app.core.workout(id)))!;
    expect(view.entries.single.exercise.name, 'Tyre flip on sand');
  });

  testWidgets('for a swap the ones like it come first, then those done lately', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.finishDay();
    await app.tap(find.byKey(const Key('start-day')));
    final session = app.session;
    final bench = session.view!.entries.first.exercise;
    await app.more('replace');
    final labels = ['pickSimilar', 'pickRecent', 'pickOthers'].map(app.state.s.ss).toList();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(find.text(labels[0]), findsOneWidget, reason: screenText());
    final first = app.names;
    expect(first, isNot(contains(bench.id)));
    await app.show(find.text(labels[1]));
    expect(find.text(labels[1]), findsOneWidget);
    if (find.text(labels[0]).evaluate().isNotEmpty) {
      expect(top(labels[1]), greaterThan(top(labels[0])));
    }
    await app.tap(find.byTooltip(app.t('close')).last);

    // To add one, those done lately come first.
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tapText(app.t('addExercise'));
    expect(find.text(labels[0]), findsNothing);
    expect(find.text(labels[1]), findsOneWidget, reason: screenText());
  });

  testWidgets('a search and the filters, one on top of the other', (tester) async {
    final app = await Harness.start(tester, language: 'zh', size: phones['320x640']!);
    await app.tap(find.byKey(const Key('free-training')));
    await app.tap(find.byKey(const Key('add-exercise')));
    await app.searchExercise('深蹲');
    expect(app.names, contains('squat'));
    await app.tap(find.byKey(const Key('filter-equipment')));
    await app.tapText('哑铃');
    expect(app.names, isNot(contains('squat')));
    expect(app.names.where((name) => name != 'new'), isNotEmpty);
    // Taken off again by a tap on the chip.
    await app.tap(find.byKey(const Key('filter-equipment')));
    expect(app.names, contains('squat'));
    await app.tap(find.byKey(const Key('filter-muscle')));
    await app.tapText('胸');
    expect(app.names, ['new'], reason: 'no squat is for the chest');
    await app.searchExercise('');
    expect(app.names, isNot(contains('new')));
    expect(app.names, isNotEmpty);
    // A name that is known is not offered as a new one.
    await app.tap(find.byKey(const Key('filter-muscle')));
    await app.searchExercise('squat');
    expect(app.names, isNot(contains('new')));
    await app.tap(find.byKey(const Key('pick-squat')));
    final entry = app.session.view!.entries.single;
    expect((entry.exercise.id, entry.sets.length), ('squat', 1));
  });
}
