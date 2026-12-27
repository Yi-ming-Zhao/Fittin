// The Plans tab on the real core: the library and its filters, a plan's page in plain
// words, and what fits on a small phone with large text.
@TestOn('vm')
library;

import 'package:fittin/app/format.dart';
import 'package:fittin/app/strings.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/plans/plan_editor_screen.dart';
import 'package:fittin/features/plans/plan_import_screen.dart';
import 'package:fittin/features/plans/plan_start.dart';
import 'package:fittin/features/plans/plan_words.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:fittin/features/plans/plans_screen.dart';
import 'package:fittin/features/plans/plans_strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const gzclp = 'gzclp-4day-12week';
const powerbuilding = 'powerbuilding-4day-12week';
const jacked = 'jacked-and-tan-2-0';
const tsa = 'tsa-intermediate-approach-2-0';
const shen = 'shenshi-five-day-split';

extension on Harness {
  String p(String key, [Map<String, Object?> values = const {}]) => state.s.ps(key, values);

  Future<ProgramView> program(String id) async => (await tester.runAsync(() => core.program(id)))!;

  /// Brings [finder] to the middle of the page that is open and leaves it there.
  Future<void> reveal(Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      240,
      scrollable: find
          .descendant(of: find.byKey(const Key('plan-detail')), matching: find.byType(Scrollable))
          .first,
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('the library shows every plan and filters them', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    expect(find.byType(PlanCard, skipOffstage: false), findsWidgets, reason: screenText());
    final programs = (await tester.runAsync(app.core.programs))!;
    for (final program in programs) {
      await app.show(find.text(program.name));
      expect(find.text(program.name), findsOneWidget);
    }
    await app.tapText(app.p('custom'));
    expect(find.byType(PlanCard), findsNothing);
    expect(find.text(app.p('emptyCustomTitle')), findsOneWidget);
    await app.tapText(app.p('builtin'));
    expect(find.byType(PlanCard), findsWidgets);
    for (final (key, page) in [('plan-new', PlanEditorScreen), ('plan-paste', PlanImportScreen)]) {
      if (key == 'plan-paste') await app.tap(find.byKey(const Key('plan-import')));
      await app.tap(find.byKey(Key(key)));
      expect(find.byType(page), findsOneWidget, reason: key);
      app.state.navigator.currentState!.popUntil((route) => route.isFirst);
      await app.settle(frames: const Duration(milliseconds: 800));
    }
    // The camera is not allowed: the page says what to do, and a code can be pasted.
    const channel = 'dev.steenbakker.mobile_scanner/scanner';
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('$channel/method'),
      (call) async => switch (call.method) {
        'state' => 2,
        'request' => false,
        _ => null,
      },
    );
    for (final events in ['event', 'deviceOrientation']) {
      messenger.setMockStreamHandler(
        EventChannel('$channel/$events'),
        MockStreamHandler.inline(onListen: (_, _) {}),
      );
    }
    await app.tap(find.byKey(const Key('plan-import')));
    await app.tap(find.byKey(const Key('plan-scan')));
    expect(find.text(app.p('scanDenied')), findsOneWidget, reason: screenText());
    await app.tap(find.widgetWithText(Pressable, app.p('pastePlan')).last);
    expect(find.byType(PlanImportScreen), findsOneWidget);
    app.state.navigator.currentState!.popUntil((route) => route.isFirst);
    await app.settle(frames: const Duration(milliseconds: 800));
    // A browser has no camera here: a code is pasted.
    app.device.system = 'web';
    await tester.runAsync(app.state.refreshHome);
    await app.settle();
    await app.tap(find.byKey(const Key('plan-import')));
    expect(find.byKey(const Key('plan-paste')), findsOneWidget);
    expect(find.byKey(const Key('plan-scan')), findsNothing);
  });

  testWidgets('the active plan comes first, with its week and its next day', (tester) async {
    final app = await Harness.start(tester);
    final home = await app.startProgram();
    await app.openTab('plans');
    final active = find.byType(ActivePlanCard);
    expect(active, findsOneWidget, reason: screenText());
    expect(
      tester.getTopLeft(active).dy,
      lessThan(tester.getTopLeft(find.byType(PlanCard).first).dy),
    );
    expect(
      find.textContaining(app.p('nextDay', {'day': home.run!.days.first.name})),
      findsOneWidget,
    );
    expect(
      find.textContaining(RegExp('week 1 of 13', caseSensitive: false)),
      findsOneWidget,
      reason: screenText(),
    );
  });

  testWidgets('a plan page: days, progression, maxes; stop asks first', (tester) async {
    final app = await Harness.start(tester);
    await app.startProgram(max: 140);
    await app.openTab('plans');
    await app.tap(find.byType(ActivePlanCard));
    final view = await app.program(gzclp);
    expect(find.byKey(const Key('plan-manage')), findsOneWidget, reason: screenText());
    // The test week has its own days.
    await app.reveal(find.byKey(const Key('week-13')));
    await tester.tap(find.byKey(const Key('week-13')));
    await app.settle();
    await app.reveal(find.byKey(const Key('plan-day-1')));
    expect(find.text('1 × 5'), findsWidgets, reason: screenText());
    await tester.drag(find.byKey(const Key('plan-detail')), const Offset(0, 3000));
    await app.settle();
    await app.reveal(find.byKey(const Key('week-1')));
    await tester.tap(find.byKey(const Key('week-1')));
    await app.settle();

    await app.reveal(find.byKey(const Key('plan-day-1')));
    expect(find.text(view.blocks.first.weeks.first.days.first.name), findsWidgets);
    expect(find.text('Starts at 85% of your 5RM · last set as many as you can'), findsWidgets);
    expect(find.text('3 × 5+'), findsWidgets);

    await app.reveal(find.byKey(const Key('plan-progression')));
    await app.reveal(find.byKey(const Key('plan-maxes')));
    expect(find.text('140 kg', findRichText: true), findsWidgets, reason: screenText());

    // Stop, but not without asking.
    await app.tap(find.byKey(const Key('plan-manage')));
    await app.tap(find.byKey(const Key('plan-stop')));
    await app.tapText(app.p('keep'));
    expect((await tester.runAsync(app.core.home))!.run, isNotNull);
    await app.tap(find.byKey(const Key('plan-manage')));
    await app.tap(find.byKey(const Key('plan-stop')));
    await app.tapText(app.p('stopYes'));
    expect((await tester.runAsync(app.core.home))!.run, isNull);
    expect(find.byKey(const Key('plan-start')), findsOneWidget);
  });

  testWidgets('a plan in words: weeks, needed maxes, progression', (tester) async {
    for (final language in ['en', 'zh']) {
      final app = await Harness.start(tester, language: language);
      final s = Strings(language);
      const needed = {gzclp: 4, powerbuilding: 3, jacked: 4, tsa: 3, shen: 0};
      const spans = {gzclp: 2, powerbuilding: 12, jacked: 6, tsa: 8, shen: 1};
      for (final id in needed.keys) {
        final view = await app.program(id);
        printOnFailure('$language $id');
        expect(splitMaxes(view).needed, hasLength(needed[id]!), reason: '$language $id');
        expect(weekSpans(view), hasLength(spans[id]!), reason: '$language $id');
        for (final group in progression(s, view)) {
          for (final move in group.moves) {
            expect(move.text, isNot(contains('{')));
            expect(move.text, isNot(contains('） ')));
          }
        }
        expect(cycleText(s, view), isNot(contains('{')));
        final day = view.blocks.first.weeks.first.days.first;
        for (final slot in day.slots) {
          for (final line in setLines(s, view, slot)) {
            expect('${line.sets} ${line.load}', isNot(contains('{')));
          }
        }
      }
      if (language == 'en') {
        final view = await app.program(gzclp);
        final first = progression(s, view).first;
        expect(first.title(s), 'Squat, Deadlift');
        expect(first.steps, ['3 × 5+', '4 × 3+', '5 × 2+', '5RM']);
        expect(
          [for (final move in first.moves) move.text.replaceAll('\u00a0', ' ')],
          [
            'All reps done: add 5 kg.',
            'Reps missed: same weight, next step.',
            'At 5 × 2+, reps missed: do 5RM with a weight you choose.',
            'At 5RM, all reps done: back to 3 × 5+ at 85% of what you lifted.',
          ],
        );
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the start: maxes on one sheet, one not known, the first weights, Today', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.tap(find.byKey(const Key('browse-plans')));
    expect(find.byType(PlanCard), findsWidgets, reason: 'Browse plans opens the tab');
    await app.tap(find.byKey(const Key('plan-$gzclp')));
    await tester.tap(find.byKey(const Key('plan-start')));
    await app.settle();
    expect(find.text(app.p('maxes')), findsOneWidget, reason: screenText());
    Future<void> type(String digits) async {
      for (final digit in digits.split('')) {
        await tester.tap(find.descendant(of: find.byType(NumberKeys), matching: find.text(digit)));
        await tester.pump();
      }
    }

    Future<void> next() async {
      await tester.tap(find.byKey(const Key('max-next')));
      await app.settle();
    }

    await type('140');
    await next();
    // The bench is not known: its sets will ask for a weight.
    await tester.tap(find.byKey(const Key('max-unknown')));
    await app.settle();
    await type('182.5');
    await next();
    expect(find.text(app.p('reviewLoads')), findsOneWidget, reason: 'the last lift');
    await type('60');
    await next();

    // The review: 85% of 140 kg is 119, loaded as 120 or 117.5 by the core.
    final maxes = [
      LiftMax(lift: 'squat', max: kg(140)),
      LiftMax(lift: 'deadlift', max: kg(182.5)),
      LiftMax(lift: 'overhead_press', max: kg(60)),
    ];
    final days = (await tester.runAsync(() => app.core.startPreview(gzclp, maxes)))!;
    final squat = days.first.slots.first.sets.firstWhere((set) => set.role is RoleWork);
    final weight = (squat.target as TargetLoad).value.weight;
    expect(
      find.text('${number(weight.value)} kg', findRichText: true),
      findsWidgets,
      reason: screenText(),
    );
    expect(find.textContaining('3 × 5+ · 85% of your 5RM'), findsWidgets);
    expect(find.textContaining(app.p('reviewSome')), findsOneWidget);
    expect(find.textContaining('5RM not entered'), findsWidgets, reason: 'bench was left out');
    // A heading of its own, not one node with the back button.
    expect(
      tester.getSemantics(find.text(app.p('reviewTitle'))),
      isSemantics(isHeader: true, isButton: false),
    );
    expect(
      tester.getSemantics(find.text(app.p('reviewTitle'))).label,
      startsWith(app.p('reviewTitle')),
    );
    final page = find
        .descendant(of: find.byType(StartReviewScreen), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('Overhead Press'), 200, scrollable: page);
    expect(find.textContaining('OHP'), findsNothing, reason: 'the library has a name for it');
    await tester.scrollUntilVisible(
      find.descendant(
        of: find.byType(StartReviewScreen),
        matching: find.byKey(const Key('header-back')),
      ),
      -300,
      scrollable: page,
    );
    expect((await tester.runAsync(app.core.home))!.run, isNull, reason: 'nothing is saved yet');

    // Back to the maxes, as they were typed; then start.
    await app.tap(find.byKey(const Key('header-back')).last);
    await app.settle(frames: const Duration(milliseconds: 1000));
    expect(find.text('182.5 kg', findRichText: true), findsOneWidget, reason: screenText());
    await next();
    await tester.tap(find.byKey(const Key('review-start')));
    await app.settle(frames: const Duration(milliseconds: 1000));
    final run = (await tester.runAsync(app.core.home))!.run!;
    expect(
      {for (final max in run.maxes) max.lift: max.max?.value},
      {'squat': 140.0, 'bench': null, 'deadlift': 182.5, 'overhead_press': 60.0},
    );
    expect(app.state.tab, 'today');
    expect(find.byKey(const Key('start-day')), findsOneWidget, reason: screenText());
  });

  testWidgets('accessory maxes are optional, and a plan without maxes goes to the review', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.openTab('plans');
    await app.tap(find.byKey(const Key('plan-$powerbuilding')));
    await tester.tap(find.byKey(const Key('plan-start')));
    await app.settle();
    expect(find.byKey(const Key('max-day4-barbell-curl')), findsNothing);
    await app.tap(find.byKey(const Key('max-optional')));
    expect(find.byKey(const Key('max-day4-barbell-curl')), findsOneWidget);
    app.state.navigator.currentState!.popUntil((route) => route.isFirst);
    await app.settle(frames: const Duration(milliseconds: 800));
    await app.tap(find.byKey(const Key('plan-$shen')));
    await tester.tap(find.byKey(const Key('plan-start')));
    await app.settle(frames: const Duration(milliseconds: 1000));
    expect(find.byKey(const Key('review-day-1')), findsOneWidget, reason: screenText());
    expect(find.text(app.p('reviewAll')), findsOneWidget);
  });

  for (final language in ['en', 'zh']) {
    testWidgets('fits 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      await app.openTab('plans');
      expectTargets(tester, 'library');
      await app.tapText(app.p('custom'));
      expectTargets(tester, 'empty library');
      await app.tapText(app.p('all'));
      for (final id in [gzclp, powerbuilding, jacked, tsa, shen]) {
        await app.tap(find.byKey(Key('plan-$id')));
        for (var i = 0; i < 40; i++) {
          expectTargets(tester, id);
          await tester.drag(find.byKey(const Key('plan-detail')), const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await app.settle();
        app.state.navigator.currentState!.pop();
        await app.settle(frames: const Duration(milliseconds: 800));
      }
      // A day, set by set.
      await app.tap(find.byKey(const Key('plan-$gzclp')));
      await app.reveal(find.byKey(const Key('plan-day-1')));
      await tester.tapAt(
        tester.getTopLeft(find.byKey(const Key('plan-day-1'))) + const Offset(60, 20),
      );
      await app.settle();
      expect(find.textContaining(app.p('warm')), findsWidgets, reason: screenText());

      // The start of every plan: the sheet, then the review to its end.
      for (final id in [gzclp, powerbuilding, jacked]) {
        app.state.navigator.currentState!.popUntil((route) => route.isFirst);
        await app.settle(frames: const Duration(milliseconds: 800));
        await app.tap(find.byKey(Key('plan-$id')));
        await tester.tap(find.byKey(const Key('plan-start')));
        await app.settle();
        expectTargets(tester, 'maxes of $id');
        for (var i = 0; i < 4 && find.byKey(const Key('review-start')).evaluate().isEmpty; i++) {
          for (final digit in ['1', '0', '2', '.', '5']) {
            await tester.tap(
              find.descendant(of: find.byType(NumberKeys), matching: find.text(digit)),
            );
          }
          await tester.tap(find.byKey(const Key('max-next')));
          await app.settle();
          expectTargets(tester, 'maxes of $id');
        }
        expect(find.byKey(const Key('review-start')), findsOneWidget, reason: screenText());
        for (var i = 0; i < 25; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 50));
        }
        expectTargets(tester, 'review of $id');
      }
    });
  }

  testWidgets('a failure is explained in the page, and Try again loads it', (tester) async {
    late _Failing failing;
    final app = await Harness.start(tester, wrap: (real) => failing = _Failing(real));
    failing.on = true;
    await app.openTab('plans');
    expect(find.text(app.p('errLibrary')), findsOneWidget, reason: screenText());
    failing.on = false;
    await app.tapText(app.t('retry'));
    expect(find.byType(PlanCard), findsWidgets);
  });
}

/// The real core, made to fail while [on].
class _Failing implements CoreChannel {
  _Failing(this.real);

  final CoreChannel real;
  bool on = false;

  @override
  Future<Uint8List> send(Uint8List request) async => on
      ? const ResponseFailed(value: FailureStorage(detail: 'disk full')).bincodeSerialize()
      : real.send(request);

  @override
  Future<void> close() => real.close();
}
