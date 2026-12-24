// The Plans tab on the real core: the library and its filters, a plan's page in plain
// words, and what fits on a small phone with large text.
@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:fittin/app/strings.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/plans/plan_words.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:fittin/features/plans/plans_screen.dart';
import 'package:fittin/features/plans/plans_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'design_test.dart' show loadFonts;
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

/// Every button on screen is at least 48 px each way.
void expectTargets(WidgetTester tester, String where) {
  for (final element in find.byType(Pressable).hitTestable().evaluate()) {
    final pressable = element.widget as Pressable;
    if (!pressable.enabled) continue;
    final size = element.size!;
    expect(
      size.width >= 47.9 && size.height >= 47.9,
      isTrue,
      reason: '$where: ${pressable.semanticLabel} is $size',
    );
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
    // The buttons of later steps open a sheet that says so.
    for (final key in ['plan-new', 'plan-paste', 'plan-scan']) {
      await app.tap(find.byKey(Key(key)));
      expect(find.textContaining(RegExp(app.p('laterTag'), caseSensitive: false)), findsOneWidget);
      await app.tapText(app.p('laterClose'));
      expect(find.byType(BottomSheet), findsNothing);
    }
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
    expect(
      find.text('Starts at 85\u00a0% of your 5RM · last set as many as you can'),
      findsWidgets,
    );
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
            'At 5RM, all reps done: back to 3 × 5+ at 85 % of what you lifted.',
          ],
        );
      }
      await tester.pumpWidget(const SizedBox());
    }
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
