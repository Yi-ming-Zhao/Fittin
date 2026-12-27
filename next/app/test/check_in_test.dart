// The private check-in on the real core: a day is filled in, an adult's yes, and deleting.
@TestOn('vm')
library;

import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/body/body_api.dart';
import 'package:fittin/features/body/check_in_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _medication = Key('private-PrivateKindMedication');

extension on Harness {
  CheckInStrings get w => CheckInStrings(state.s);

  Future<CheckInView> today() async => (await tester.runAsync(core.checkIn))!;

  Future<void> openCheckIn() async {
    await openTab('body');
    await tap(find.byKey(const Key('check-in')));
  }

  Future<void> keys(String text) async {
    for (final key in text.split('')) {
      await tester.tap(
        find.descendant(of: find.byType(BottomSheet), matching: find.text(key)).last,
      );
      await tester.pump();
    }
  }

  Future<void> writeMedication(String words) async {
    await tap(find.byKey(_medication));
    await tapText(w.adultYes);
    await tester.enterText(find.byKey(const Key('words')), words);
    await tester.pump();
    await tap(find.byKey(const Key('words-save')));
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('a day is filled in with taps, and a second tap takes one back', (tester) async {
    final app = await Harness.start(tester);
    await app.openCheckIn();
    expect(find.text(app.w.promise), findsOneWidget);
    expect(find.byKey(const Key('check-in-clear')), findsNothing);
    await app.tap(find.byKey(const Key('sleep-quality-4')));
    await app.tap(find.byKey(const Key('energy-3')));
    await app.tap(find.byKey(const Key('recovery-5')));
    await app.tap(find.byKey(const Key('energy-3')));
    expect(find.byKey(const Key('trigger')), findsNothing);
    await app.tap(find.byKey(const Key('discomfort-2')));
    await app.tap(find.byKey(const Key('part-BodyPartKnee')));
    await app.tap(find.byKey(const Key('trigger')));
    await tester.enterText(find.byKey(const Key('words')), 'deep squats');
    await tester.pump();
    await app.tap(find.byKey(const Key('words-save')));
    expect(find.text('deep squats'), findsOneWidget);
    final form = (await app.today()).form;
    expect((form.sleepQuality, form.energy, form.recovery), (4, null, 5));
    expect((form.discomfort, form.part, form.trigger), (2, const BodyPartKnee(), 'deep squats'));
  });

  testWidgets('a number says where it is from, and one that cannot be is refused', (tester) async {
    final app = await Harness.start(tester);
    await app.openCheckIn();
    await app.tap(find.byKey(const Key('check-in-sleep')));
    await app.keys('25');
    await app.tap(find.byKey(const Key('reading-save')));
    expect(find.text(app.w.problem(const CheckInProblemSleepHours())), findsOneWidget);
    await app.tap(find.byKey(const Key('reading')));
    await app.keys('7.5');
    await app.tapText(app.w.device);
    await app.tap(find.byKey(const Key('reading-save')));
    expect(find.text(app.w.reading(7.5, 'h')), findsOneWidget);
    expect(find.text(app.w.device), findsOneWidget);
    expect(
      (await app.today()).form.sleepHours,
      const Reading(value: 7.5, source: ReadingSourceDevice()),
    );

    await app.tap(find.byKey(const Key('check-in-sleep')));
    await app.tap(find.byKey(const Key('reading-delete')));
    expect((await app.today()).form.sleepHours, isNull);
  });

  testWidgets('a private entry asks for an adult each time and never shows its words', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openCheckIn();
    await app.tap(find.byKey(_medication));
    expect(find.text(app.w.adultBody), findsOneWidget);
    await app.tapText(app.w.notNow);
    expect(find.byKey(const Key('words')), findsNothing);

    await app.writeMedication('ibuprofen');
    expect(find.text(app.w.recorded), findsOneWidget);
    expect(find.textContaining('ibuprofen'), findsNothing);
    expect((await app.today()).private, [const PrivateKindMedication()]);

    // It opens for whoever wrote it, and is deleted alone.
    await app.tap(find.byKey(_medication));
    expect(find.text('ibuprofen'), findsOneWidget);
    await app.tap(find.byKey(const Key('words-delete')));
    expect((await app.today()).private, isEmpty);
    // The next one asks again.
    await app.tap(find.byKey(_medication));
    expect(find.text(app.w.adultBody), findsOneWidget);
  });

  testWidgets('another day is its own, and a day is cleared at once', (tester) async {
    final app = await Harness.start(tester);
    await app.openCheckIn();
    expect(tester.widget<GlassIconButton>(find.byKey(const Key('day-after'))).onPressed, isNull);
    await app.tap(find.byKey(const Key('sleep-quality-4')));
    await app.writeMedication('ibuprofen');
    await app.tap(find.byKey(const Key('day-before')));
    expect(find.byKey(const Key('check-in-clear')), findsNothing);
    await app.tap(find.byKey(const Key('day-after')));

    await app.tap(find.byKey(const Key('check-in-clear')));
    await app.tapText(app.w.keep);
    expect((await app.today()).form.sleepQuality, 4);
    await app.tap(find.byKey(const Key('check-in-clear')));
    await tester.tap(
      find.descendant(of: find.byType(BottomSheet), matching: find.text(app.w.clear)),
    );
    await app.settle();
    final today = await app.today();
    expect((today.form.sleepQuality, today.private.length), (null, 0));
    expect(find.byKey(const Key('check-in-clear')), findsNothing);
  });

  for (final language in ['en', 'zh']) {
    testWidgets('the check-in fits 320 × 640 with large text: $language', (tester) async {
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final targets = meetsGuideline(androidTapTargetGuideline);
      await app.openCheckIn();
      await expectLater(tester, targets);
      await app.tap(find.byKey(const Key('discomfort-10')));
      await app.show(find.byKey(const Key('trigger')));
      await expectLater(tester, targets);
      await app.tap(find.byKey(const Key('check-in-hrv')));
      await expectLater(tester, targets);
      await app.keys('62');
      await app.tap(find.byKey(const Key('reading-save')));
      await app.tap(find.byKey(_medication));
      await expectLater(tester, targets);
      await app.tapText(app.w.adultYes);
      await expectLater(tester, targets);
      await tester.enterText(find.byKey(const Key('words')), 'x');
      await tester.pump();
      await app.tap(find.byKey(const Key('words-save')));
      await app.show(find.byKey(const Key('check-in-clear')));
      await expectLater(tester, targets);
    });
  }
}
