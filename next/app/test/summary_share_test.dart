// The summary of a workout, on the real core: what the lifter never did before, and the
// picture and the text for a friend.
@TestOn('vm')
library;

import 'dart:async';

import 'package:fittin/app/ids.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/summary/share_card.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  Future<void> showSummary(WorkoutView view) async {
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    final summary = MaterialPageRoute<void>(
      builder: (_) => SummaryScreen(workoutId: view.id, initial: view),
    );
    unawaited(navigator.push(summary));
    await settle();
  }

  /// Days of the program until one has a record, on its summary.
  Future<WorkoutView> toRecord() async {
    await startProgram();
    for (var day = 0; day < 8; day++) {
      final view = await finishDay();
      if (view.records.isEmpty) continue;
      await showSummary(view);
      return view;
    }
    throw StateError('no record in eight days');
  }
}

void main() {
  testWidgets('each set of an exercise: done with its estimate, or left out', (tester) async {
    final app = await Harness.start(tester);
    final run = (await app.startProgram()).run!;
    final view = (await tester.runAsync(() async {
      final open = await app.core.startWorkout(id: newId(), day: run.nextDay ?? 0);
      final sets = open.entries.first.sets;
      final warm = sets.first, work = sets.where((set) => set.role is RoleWork).toList();
      return app.core.command(
        workout: open.id,
        id: newId(),
        changes: [
          ChangeRecord(
            set: warm.id,
            done: DoneSet(weight: warm.aimWeight, reps: 5),
          ),
          ChangeRecord(
            set: work[0].id,
            done: DoneSet(weight: kg(100), reps: 5, rpe: 8.5),
          ),
          ChangeDrops(
            set: work[0].id,
            done: [DropSet(weight: kg(80), reps: 8)],
          ),
          ChangeRecord(
            set: work[1].id,
            done: DoneSet(weight: kg(90), reps: 5),
          ),
          ChangeSkipSet(set: work[2].id, skipped: true),
          const ChangeFinish(),
        ],
      );
    }))!;
    await app.showSummary(view);
    final sets = view.entries.first.sets;
    final work = sets.where((set) => set.role is RoleWork).toList();
    Finder of(SetView set, Finder what) =>
        find.descendant(of: find.byKey(Key('set-${set.id}')), matching: what);
    final best = find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == app.state.s.su('bestSet'),
    );
    await app.show(find.byKey(Key('set-${work[2].id}')));
    expect(of(work[0], find.text('100 × 5')), findsOneWidget, reason: screenText());
    expect(of(work[0], find.text('8.5')), findsOneWidget);
    // What followed it has a line of its own under the set.
    expect(work[0].drops, [DropSet(weight: kg(80), reps: 8)]);
    expect(of(work[0], find.text('↳ 80 × 8')), findsOneWidget);
    expect(of(work[0], best), findsOneWidget);
    expect(of(work[1], best), findsNothing);
    expect(of(work[1], find.text('90 × 5')), findsOneWidget);
    expect(of(work[2], find.text(app.t('leftOut'))), findsOneWidget);
    expect(work[2].done, isNull);
  });

  for (final language in ['en', 'zh']) {
    testWidgets('new records are named, with what was the best before: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: phones['320x640']!);
      final view = await app.toRecord();
      final s = app.state.s;
      final card = find.byKey(const Key('records'));
      expect(card, findsOneWidget, reason: screenText());
      final record = view.records.first;
      expect(find.descendant(of: card, matching: find.text(record.exercise.name)), findsWidgets);
      await app.show(find.byKey(Key('set-${record.set}')));
      final tag = find.byWidgetPredicate(
        (widget) => widget is Icon && widget.semanticLabel == s.su('recordTag'),
      );
      expect(
        find.descendant(of: find.byKey(Key('set-${record.set}')), matching: tag),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a workout as a picture of 1080 × 1440, and as text', (tester) async {
    final app = await Harness.start(tester);
    final view = await app.toRecord();
    final s = app.state.s;
    await app.tap(find.byKey(const Key('share')));
    expect(tester.getSize(find.byType(ShareCard)), ShareCard.size);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('share-picture')));
      for (var i = 0; i < 100 && app.device.pictures.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await app.settle();
    final png = app.device.pictures.values.single;
    expect(png.sublist(1, 4), 'PNG'.codeUnits);
    final size = ByteData.sublistView(png, 16, 24);
    expect((size.getUint32(0), size.getUint32(4)), (1080, 1440));
    expect(find.byType(ShareCard), findsNothing, reason: 'the sheet closes');

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await app.tap(find.byKey(const Key('share')));
    await app.tap(find.byKey(const Key('share-text')));
    expect(copied, workoutAsText(s, view));
    final first = view.entries.first;
    expect(copied, contains('\n${first.exercise.name}: '));
    expect(copied, contains(s.su('volume')));
    expect(find.text(s.su('shareCopied')), findsOneWidget);
  });
}
