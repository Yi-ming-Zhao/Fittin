// Every screen and sheet of the app, in both languages, on a small phone (320×640) and a
// common one (390×844), on the real core. A text that does not fit fails the test: Flutter
// reports an overflow as an error.
@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:fittin/app/format.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/history/history_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_channel.dart';
import 'helpers.dart';

/// The real core, made to fail on purpose.
class FailingChannel implements CoreChannel {
  FailingChannel(this.real);

  final CoreChannel real;

  /// How many of the next requests are answered with a storage failure.
  int failures = 0;

  @override
  Future<Uint8List> send(Uint8List request) async {
    if (failures > 0) {
      failures--;
      return const ResponseFailed(value: FailureStorage(detail: 'disk full')).bincodeSerialize();
    }
    return real.send(request);
  }

  @override
  Future<void> close() => real.close();
}

extension on Harness {
  Future<void> closeSheet() async {
    expect(find.byType(BottomSheet), findsWidgets, reason: 'a sheet is open');
    await tap(find.byTooltip(t('close')).last);
    expect(find.byType(BottomSheet), findsNothing);
  }

  /// Back, and wait until the screen that left is gone, so the next back is its own.
  Future<void> back() async {
    // The header scrolls with the screen, so it may be above.
    await show(find.byTooltip(t('back')));
    await tap(find.byTooltip(t('back')).last);
    await settle(frames: const Duration(milliseconds: 1000));
  }
}

void main() {
  for (final language in ['en', 'zh']) {
    for (final MapEntry(key: phone, value: size) in phones.entries) {
      testWidgets('every screen fits: $language, $phone', (tester) async {
        final app = await Harness.start(tester, language: language, size: size);

        // Start, and Settings before any program.
        expect(find.byKey(const Key('browse-plans')), findsOneWidget, reason: screenText());
        await app.openPrograms();
        expect(find.text(app.t('chooseProgram')), findsOneWidget, reason: screenText());
        final programs = (await tester.runAsync(app.core.programs))!;
        for (final program in programs) {
          await app.show(find.text(program.name));
          expect(find.text(program.name), findsWidgets, reason: program.id);
        }
        await app.back();
        await app.openTab('me');
        await app.show(find.text(app.t('about')));
        expect(find.text(app.t('about')), findsOneWidget, reason: screenText());
        expect(find.byKey(const Key('end-program')), findsNothing);
        await app.openTab('today');
        await app.openPrograms();

        // Setup, with the pad.
        final gzclp = programs.firstWhere((program) => program.id.contains('gzclp'));
        await app.tapText(gzclp.name);
        final setup = (await tester.runAsync(() => app.core.setup(gzclp.id)))!;
        await app.tapText(liftName(setup.maxes.first.name));
        expect(find.text(kindHelp(app.state.s, setup.maxes.first.kind)), findsWidgets);
        await app.pad('80');
        await app.tapText(app.t('startProgram'));

        // Today, and why a weight is what it is.
        expect(find.byKey(const Key('start-day')), findsOneWidget, reason: screenText());
        await app.show(find.byKey(const Key('why-link')));
        await app.tap(find.byKey(const Key('why-link')).first);
        await app.closeSheet();
        await app.tap(find.byKey(const Key('choose-day')));
        await app.tap(find.byKey(const Key('day-0')));
        await app.tap(find.byKey(const Key('maxes')));
        await app.closeSheet();

        // The session and every sheet in it.
        await app.tap(find.byKey(const Key('start-day')));
        expect(find.byKey(const Key('set-panel')), findsOneWidget, reason: screenText());
        final open = (await tester.runAsync(app.core.home))!.open.single;
        final view = (await tester.runAsync(() => app.core.workout(open.id)))!;
        await app.tap(find.byTooltip(app.t('whyWeight')));
        await app.closeSheet();
        await app.tap(find.byTooltip(app.t('setOptions')));
        await app.closeSheet();
        await app.tap(
          find.byTooltip(app.t('exOptions', {'name': view.entries.first.exercise.name})).first,
        );
        await app.closeSheet();
        final weight = find.descendant(
          of: find.byKey(const Key('weight-row')),
          matching: find.byType(InkWell),
        );
        await app.tap(weight.at(1));
        await app.closeSheet();
        await app.tap(find.byKey(const Key('done')));
        expect(find.byKey(const Key('rest')), findsOneWidget);
        await app.tap(find.byTooltip(app.t('menu')));
        await app.tapText(app.t('addExercise'));
        expect(find.byKey(const Key('exercise-search')), findsOneWidget);
        await app.closeSheet();

        // The summary.
        await app.tap(find.byKey(const Key('finish')));
        expect(find.byKey(const Key('effects')), findsOneWidget, reason: screenText());
        await app.tap(find.byKey(const Key('back-today')));

        // History, the finished workout, and its correction sheet.
        await app.openHistory();
        final card = (await tester.runAsync(app.core.history))!.single;
        await app.tap(find.byKey(Key('workout-${card.id}')));
        expect(find.text(app.t('tapToCorrect')), findsOneWidget, reason: screenText());
        final record = (await tester.runAsync(() => app.core.workout(card.id)))!;
        await app.tap(find.byKey(Key('set-${record.entries.first.sets.first.id}')));
        expect(find.text(app.t('correctTitle')), findsOneWidget);
        await app.closeSheet();
        await app.tap(find.byTooltip(app.t('menu')));
        expect(find.text(app.t('continueThis')), findsOneWidget);
        await app.closeSheet();
        await app.back();
        await app.back();

        // An empty workout, put away, and Discarded.
        await app.tap(find.byKey(const Key('free-training')));
        await app.tap(find.byTooltip(app.t('menu')));
        await app.tapText(app.t('discardWorkout'));
        expect(find.text(app.t('discardQ')), findsOneWidget, reason: screenText());
        await app.tapText(app.t('discardWorkout'));
        await app.openPutAway();
        expect(find.text(app.t('restore')), findsOneWidget, reason: screenText());
        await app.back();
        await app.back();

        // Settings with a program: ending it asks first.
        await app.openTab('me');
        await app.tap(find.byKey(const Key('end-program')));
        expect(find.text(app.t('endIt')), findsOneWidget);
        await app.tapText(app.t('cancel'));
        expect(find.byKey(const Key('backups')), findsOneWidget);
      });
    }
  }

  for (final web in [true, false]) {
    testWidgets('a core that cannot be reached is said once, over everything (web: $web)', (
      tester,
    ) async {
      final fake = FakeChannel()..unavailable = 'no worker';
      final app = await Harness.start(tester, channel: fake, size: phones['320x640']!);
      app.device.isWeb = web;
      await app.state.start();
      await app.settle();
      expect(find.byKey(const Key('unavailable')), findsOneWidget);
      expect(find.text(app.t(web ? 'errTabTitle' : 'errOpenTitle')), findsOneWidget);
      // In a browser the tab can be loaded again once the other tab is closed.
      expect(find.byKey(const Key('reload')), web ? findsOneWidget : findsNothing);
      if (web) {
        await app.tap(find.byKey(const Key('reload')));
        expect(app.device.reloads, 1);
      }
    });
  }

  testWidgets('a refusal of the core is said, and Try again asks again', (tester) async {
    late FailingChannel failing;
    final app = await Harness.start(tester, wrap: (real) => failing = FailingChannel(real));
    failing.failures = 1;
    await app.openHistory();
    expect(find.text(app.t('errStorage')), findsWidgets, reason: screenText());
    expect(find.text(HistoryStrings(app.state.s).emptyTitle), findsNothing);
    // History says it could not read, instead of "No finished workouts yet".
    expect(find.byType(ErrorState), findsOneWidget);
    await app.tap(
      find.descendant(of: find.byType(Toast), matching: find.text(app.t('retry'))).last,
    );
    expect(find.text(HistoryStrings(app.state.s).emptyTitle), findsOneWidget, reason: screenText());
    expect(failing.failures, 0);
  });
}
