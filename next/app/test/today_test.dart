// Today and History: what they show for a plan, an open workout, no plan and a history,
// on the real core, and that nothing overflows at 320 px with large text.
@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:fittin/app/format.dart';
import 'package:fittin/app/ids.dart';
import 'package:fittin/app/strings.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/widgets/workout_row.dart';
import 'package:fittin/features/today/hero_card.dart';
import 'package:fittin/features/today/prescription.dart';
import 'package:fittin/features/today/today_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

PlannedSet _set(Reps reps, {double? weight, double? rpe}) => PlannedSet(
  role: const RoleWork(),
  reps: reps,
  rpe: rpe,
  optional: false,
  drops: const [],
  target: weight == null
      ? const TargetOpen()
      : TargetLoad(
          value: Load(weight: kg(weight), exact: kg(weight), why: const WhyFixed()),
        ),
  drops: const [],
);

String _scheme(List<PlannedSet> sets) => Prescription.of(
  const Strings('en'),
  PlannedSlot(
    exercise: const ExerciseName(id: 'squat', name: 'Squat'),
    hint: '',
    sets: sets,
    lastTime: const [],
    lastTimeOtherDay: false,
    equipment: null,
    perHand: false,
  ),
).scheme;

/// The real core, which refuses to say a day's weights while [broken].
class _NoDay implements CoreChannel {
  _NoDay(this._real);

  final CoreChannel _real;
  bool broken = false;

  @override
  Future<Uint8List> send(Uint8List request) async =>
      broken && Request.bincodeDeserialize(request) is RequestDay
      ? const ResponseFailed(value: FailureStorage(detail: 'disk full')).bincodeSerialize()
      : _real.send(request);

  @override
  Future<void> close() => _real.close();
}

void main() {
  // With the test font every letter is as wide as it is tall, and nothing fits.
  setUpAll(loadFonts);

  test('sets are written the way lifters write them', () {
    const five = RepsFixed(reps: 5), three = RepsFixed(reps: 3), one = RepsFixed(reps: 1);
    expect(_scheme([for (var i = 0; i < 3; i++) _set(five, weight: 100)]), '3 × 5');
    expect(
      _scheme([
        for (var i = 0; i < 4; i++) _set(three, weight: 100),
        _set(const RepsAmrap(min: 3), weight: 100),
      ]),
      '5 × 3+',
    );
    expect(_scheme([_set(five), _set(three), _set(const RepsAmrap(min: 1))]), '5/3/1+');
    expect(
      _scheme([
        _set(one, weight: 140, rpe: 8),
        for (var i = 0; i < 4; i++) _set(five, weight: 110),
      ]),
      '1 × 1 + 4 × 5 @8',
    );
    // Without a least number, as Plans says it.
    expect(_scheme([for (var i = 0; i < 4; i++) _set(const RepsAmrap(min: 1))]), '4 × max');
    expect(_scheme([_set(const RepsRange(min: 8, max: 12))]), '1 × 8–12');
  });

  test('the greeting follows the clock and the name', () {
    const w = TodayStrings(Strings('en'));
    expect(w.greeting(DateTime(2026, 12, 21, 8), null), 'Good morning');
    expect(w.greeting(DateTime(2026, 12, 21, 19), 'Alex'), 'Good evening, Alex');
    expect(
      const TodayStrings(Strings('zh')).greeting(DateTime(2026, 12, 21, 13), 'Alex'),
      '下午好，Alex',
    );
  });

  test('estimates are shown to 0.5 kg or 1 lb, and a workout in minutes', () {
    expect(estimateText(kg(152.57)), '152.5\u00a0kg');
    expect(estimateNumber(kg(100.8)), '101');
    expect(estimateText(Weight(value: 336.4, unit: const WeightUnitLbs())), '336\u00a0lb');
    expect(roundEstimate(kg(-0.2)).value, 0);
    DoneSet done(double? weight, int reps) =>
        DoneSet(weight: weight == null ? null : kg(weight), reps: reps);
    const en = Strings('en');
    expect(
      shortSets(en, [
        for (final n in [3, 3, 3, 4]) done(97.5, n),
      ]),
      ['97.5 × 3, 3, 3, 4'],
    );
    expect(shortSets(en, [done(140, 1), done(110, 5), done(110, 4)]), ['140 × 1', '110 × 5, 4']);
    expect(shortSets(en, [done(null, 8), done(null, 6)]), ['BW × 8, 6']);
    expect(durationText(const Strings('en'), 67 * 60000), '67 min');
    expect(durationText(const Strings('zh'), 67 * 60000), '67 分钟');
  });

  testWidgets('weights that cannot be read are said in the card, and asked for again', (
    tester,
  ) async {
    late _NoDay channel;
    final app = await Harness.start(tester, wrap: (real) => channel = _NoDay(real));
    channel.broken = true;
    final home = await app.startProgram();
    await app.show(find.byKey(const Key('day-retry')));
    expect(find.text(home.run!.days.first.exercises.first), findsOneWidget, reason: screenText());
    channel.broken = false;
    await app.tap(find.byKey(const Key('day-retry')));
    expect(find.byKey(const Key('day-retry')), findsNothing);
    expect(find.byKey(const Key('why-link')), findsWidgets, reason: screenText());
  });

  testWidgets('Today with an open workout comes to rest', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.tap(find.byKey(const Key('start-day')));
    await app.tap(find.byTooltip(app.t('back')).last);
    expect(find.byKey(const Key('continue-workout')), findsOneWidget, reason: screenText());
    expect(find.byType(PulsingDot), findsOneWidget);
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('without a finished workout there is no link to History', (tester) async {
    final app = await Harness.start(tester);
    await app.show(find.text(TodayStrings(app.state.s).recent));
    expect(find.textContaining(app.t('history')), findsNothing, reason: screenText());
  });

  testWidgets('another day of the week can be chosen and started', (tester) async {
    final app = await Harness.start(tester);
    final home = await app.startProgram();
    final day = home.run!.days[2];
    await app.tap(find.byKey(const Key('choose-day')));
    await app.tap(find.byKey(Key('day-${day.day}')));
    expect(find.text(day.name), findsOneWidget, reason: screenText());
    await app.tap(find.byKey(const Key('start-day')));
    final open = (await tester.runAsync(app.core.home))!.open.single;
    expect(open.title, day.name);
  });

  testWidgets('a max that is not known is asked for from the day', (tester) async {
    final app = await Harness.start(tester);
    await tester.runAsync(() async {
      final program = (await app.core.programs()).firstWhere((p) => p.id.contains('gzclp'));
      app.state.showHome(
        await app.core.startRun(id: newId(), program: program.id, maxes: const []),
      );
    });
    await app.settle();
    await app.tap(find.byKey(const Key('maxes')));
    final max = app.state.home!.run!.maxes.first;
    expect(max.max, isNull);
    await app.tap(
      find.descendant(of: find.byType(BottomSheet), matching: find.byType(SettingsRow)).first,
    );
    await app.pad('120');
    expect(app.state.home!.run!.maxes.first.max, kg(120));
  });

  testWidgets('history groups workouts by month with their totals', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram();
    await app.finishDay();
    await app.finishDay();
    await app.show(find.byType(WorkoutRow));
    expect(find.byType(WorkoutRow), findsWidgets, reason: 'the last workouts are on Today');
    await app.openHistory();
    expect(find.byType(WorkoutRow), findsNWidgets(2), reason: screenText());
    expect(find.byType(WorkoutGroup), findsOneWidget, reason: 'one card for the month');
    expect(find.textContaining('2 sessions · '), findsOneWidget, reason: screenText());
  });

  for (final language in ['en', 'zh']) {
    testWidgets('Today and History fit 320 px with text ×1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 2400));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await app.startProgram();
      await app.finishDay();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      // What the card says of the week stays clear of the calendar button.
      final eyebrow = find.ancestor(
        of: find.textContaining(TodayStrings(app.state.s).week(1)).first,
        matching: find.byType(FirstFit),
      );
      expect(
        tester.getRect(eyebrow).right,
        lessThanOrEqualTo(tester.getRect(find.byKey(const Key('choose-day'))).left),
      );
      await app.tap(find.byKey(const Key('choose-day')));
      await app.tap(find.byKey(const Key('day-1')));
      await app.openHistory();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await app.tap(find.byTooltip(app.t('back')).last);
      await app.tap(find.byKey(const Key('start-day')));
      await app.tap(find.byTooltip(app.t('back')).last);
      expect(find.byKey(const Key('continue-workout')), findsOneWidget);
    });
  }
}
