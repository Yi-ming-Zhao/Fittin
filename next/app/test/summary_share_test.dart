// The summary of a workout, on the real core: what the lifter never did before, and the
// picture and the text for a friend.
@TestOn('vm')
library;

import 'dart:async';

import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/summary/share_card.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

extension on Harness {
  /// Days of the program until one has a record, on its summary.
  Future<WorkoutView> toRecord() async {
    await startProgram();
    for (var day = 0; day < 8; day++) {
      final view = await finishDay();
      if (view.records.isEmpty) continue;
      final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
      final summary = MaterialPageRoute<void>(
        builder: (_) => SummaryScreen(workoutId: view.id, initial: view),
      );
      unawaited(navigator.push(summary));
      await settle();
      return view;
    }
    throw StateError('no record in eight days');
  }
}

void main() {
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
      expect(find.bySemanticsLabel(s.su('recordTag')), findsWidgets);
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
