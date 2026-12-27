// The main pages on a wide screen: two columns of the width of a phone, which are read one
// after the other; on a narrower one a single column in the same order.
@TestOn('vm')
library;

import 'package:fittin/app/state.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/session/side.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  /// The cards that are on the screen, none wider than a phone's.
  List<Rect> cards(WidgetTester tester, String where) {
    final all = [
      for (final card in find.byType(FittinCard).hitTestable().evaluate())
        tester.getRect(find.byWidget(card.widget)),
    ];
    for (final card in all) {
      expect(card.width, lessThanOrEqualTo(Space.column), reason: where);
    }
    return all;
  }

  testWidgets('from 840 px the main pages have two columns with 24 px between them', (
    tester,
  ) async {
    final app = await Harness.start(tester, size: const Size(1024, 768));
    await app.startProgram();
    await app.finishDay();
    const left = (1024 - TwoColumns.widest) / 2;
    const right = left + Space.column + 24;
    Future<void> look(String where) async {
      await app.settle();
      final lefts = {for (final card in cards(tester, where)) card.left};
      expect(lefts, containsAll([left, right]), reason: where);
      for (final edge in lefts) {
        expect(edge < left + Space.column || edge >= right, isTrue, reason: '$where: $edge');
      }
    }

    await look('today');
    for (final tab in ['pr', 'body', 'me']) {
      await app.openTab(tab);
      await look(tab);
    }
    app.state.openBodyPage(BodyTabPage.cardio);
    await app.openTab('body');
    await look('cardio');
    // At the least width both still fit, a little narrower.
    tester.view.physicalSize = const Size(840, 768);
    await app.settle();
    expect({for (final card in cards(tester, '840')) card.left}, containsAll([20, 432]));
    // One pixel less, and it is one column.
    tester.view.physicalSize = const Size(839, 768);
    await app.settle();
    expect({
      for (final card in cards(tester, '839')) card.left,
    }, everyElement(inInclusiveRange((839 - 430) / 2, 839 / 2 + 215)));
  });

  testWidgets('a screen reader goes down the left column before the right one', (tester) async {
    final semantics = tester.ensureSemantics();
    Widget card(String name) => SizedBox(height: 60, child: Text(name));
    for (final width in [390.0, 1024.0]) {
      tester.view
        ..physicalSize = Size(width, 768)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => SingleChildScrollView(
              child: TwoColumns(
                left: [card('one'), card('two'), card('three')],
                right: [card('four'), card('five')],
              ),
            ),
          ),
        ),
      );
      final read = <String>[];
      void walk(SemanticsNode node) {
        if (node.label.isNotEmpty) read.add(node.label);
        node.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder).forEach(walk);
      }

      walk(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
      expect(read, ['one', 'two', 'three', 'four', 'five'], reason: '$width');
    }
    semantics.dispose();
  });

  testWidgets('next to the set stand the exercises and the notes', (tester) async {
    final app = await Harness.start(tester, size: const Size(1024, 768));
    await app.startProgram();
    await app.tap(find.byKey(const Key('start-day')));
    await tester.runAsync(app.state.refreshHome);
    final side = find.byType(SessionSide);
    expect(side, findsOneWidget, reason: screenText());
    expect(tester.getSize(side).width, Space.column);
    final view = (await tester.runAsync(() => app.core.workout(app.state.home!.open.first.id)))!;
    String title() => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(const Key('exercise-title')),
            matching: find.text(view.entries.last.exercise.name),
          ),
        )
        .data!;
    // A tap on the list shows the exercise; no sheet is in the way.
    await app.tap(find.byKey(Key('exercise-${view.entries.last.id}')));
    expect(title(), view.entries.last.exercise.name);
    expect(side, findsOneWidget);

    // Dragged below the next one, where the list stands.
    final first = view.entries.first.id;
    final drag = await tester.startGesture(tester.getCenter(find.byKey(Key('drag-$first'))));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, 9));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await drag.up();
    await app.settle();
    final moved = (await tester.runAsync(() => app.core.workout(view.id)))!;
    expect(moved.entries[1].id, first);
    double y(String id) => tester.getTopLeft(find.byKey(Key('exercise-$id'))).dy;
    expect(y(first), greaterThan(y(moved.entries.first.id)));

    await app.tap(find.byKey(const Key('note-workout')));
    await tester.enterText(find.byType(TextField), 'Slept badly');
    await app.tapText(app.t('saveNote'));
    expect(find.descendant(of: side, matching: find.text('Slept badly')), findsOneWidget);

    // A phone has only the set; the exercises are in their sheet.
    tester.view.physicalSize = const Size(390, 844);
    await app.settle();
    expect(side, findsNothing);
  });
}
