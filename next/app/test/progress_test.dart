// The progress pages on the real core: the PR tab, one lift, milestones, volume, muscles and
// the calendar; every number opens the sets it comes from; and all of it fits a small phone.
@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:fittin/app/format.dart';
import 'package:fittin/app/ids.dart';
import 'package:fittin/app/strings.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/cardio/cardio_api.dart';
import 'package:fittin/features/cardio/cardio_record_screen.dart';
import 'package:fittin/features/progress/body_shapes.dart';
import 'package:fittin/features/progress/calendar_screen.dart';
import 'package:fittin/features/progress/lift_screen.dart';
import 'package:fittin/features/progress/milestones_screen.dart';
import 'package:fittin/features/progress/progress_screen.dart';
import 'package:fittin/features/progress/progress_strings.dart';
import 'package:fittin/features/progress/progress_widgets.dart';
import 'package:fittin/features/progress/review_sets.dart';
import 'package:fittin/features/progress/review_strings.dart';
import 'package:fittin/features/session/session_screen.dart';
import 'package:fittin/features/summary/summary_screen.dart';
import 'package:fittin/widgets/month_grid.dart';
import 'package:fittin/widgets/workout_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';
import 'kinds_test.dart' show variants;

/// An exercise with its sets: kilograms (0 for none), reps, RPE.
typedef Did = (String id, String name, List<(double, int, double?)> sets);

const squat = 'squat', bench = 'bench_press', deadlift = 'deadlift';

Did sq(List<(double, int, double?)> sets) => (squat, 'Squat', sets);
Did bp(List<(double, int, double?)> sets) => (bench, 'Bench Press', sets);
Did dl(List<(double, int, double?)> sets) => (deadlift, 'Deadlift', sets);
Did row(List<(double, int, double?)> sets) => ('barbell_row', 'Barbell Row', sets);

extension on Harness {
  ProgressStrings get w => ProgressStrings(state.s);

  /// Half an hour of cardio, `days` ago at noon; today a minute ago.
  Future<void> ran(String id, int days, {String activity = 'cardio:running', double? km}) async {
    final now = DateTime.now();
    final when = days == 0
        ? now.subtract(const Duration(minutes: 1))
        : DateTime(now.year, now.month, now.day - days, 12);
    final saved = await tester.runAsync(
      () => core.saveCardioRecord(
        id,
        CardioForm(
          activity: activity,
          at: when.millisecondsSinceEpoch.toDouble(),
          metrics: [
            const MetricValue(metric: CardioMetricDuration(), value: 1800),
            if (km != null) MetricValue(metric: const CardioMetricDistance(), value: km),
          ],
          note: '',
        ),
      ),
    );
    expect(saved!.problems, isEmpty);
  }

  /// A finished workout of the lifter's own, `days` ago at noon.
  Future<String> did(int days, List<Did> exercises) async {
    final id = newId();
    final now = DateTime.now();
    final noon = DateTime(now.year, now.month, now.day - days, days == 0 ? now.hour : 12);
    await tester.runAsync(() async {
      await core.startWorkout(id: id);
      final changes = <Change>[];
      String? before;
      for (final (at, (exercise, name, sets)) in exercises.indexed) {
        final entry = 'x$at';
        changes.add(
          ChangeAddEntry(
            entry: entry,
            after: before,
            exercise: ExerciseName(id: exercise, name: name),
          ),
        );
        before = entry;
        String? last;
        for (final (number, (weight, reps, rpe)) in sets.indexed) {
          final set = '${entry}s$number';
          changes
            ..add(
              ChangeAddSet(
                entry: entry,
                set: set,
                after: last,
                role: const RoleWork(),
                weight: null,
                reps: null,
              ),
            )
            ..add(
              ChangeRecord(
                set: set,
                done: DoneSet(weight: weight == 0 ? null : kg(weight), reps: reps, rpe: rpe),
              ),
            );
          last = set;
        }
      }
      changes
        ..add(ChangeStartedAt(at: noon.millisecondsSinceEpoch.toDouble()))
        ..add(const ChangeFinish());
      final view = await core.command(workout: id, id: newId(), changes: changes);
      expect(view.ignored, isEmpty);
    });
    return id;
  }

  /// Ten weeks: a squat that grows, a bench press that is stuck, a deadlift with singles.
  Future<void> lifter() async {
    await did(70, [
      sq([(120, 5, 8)]),
      bp([(100, 5, 9)]),
      dl([(165, 1, 9)]),
    ]);
    for (final (week, days) in [35, 28, 21, 14, 7].indexed) {
      await did(days, [
        sq([(125 + 5.0 * week, 5, 8), (110, 8, 7)]),
        bp([(90, 5, 8), (90, 5, null)]),
        dl([(170 + 5.0 * week, 1, 9)]),
        row([(70, 10, 5)]),
      ]);
    }
    await tester.runAsync(state.refreshHome);
    await settle();
  }

  /// Back to the page before, and wait until this one is gone.
  Future<void> back() async {
    state.navigator.currentState!.pop();
    await settle(frames: const Duration(milliseconds: 800));
  }

  Future<void> open(Key key) => tap(find.byKey(key));
}

Finder inKey(String key, Finder finder) =>
    find.descendant(of: find.byKey(Key(key)), matching: finder);

Finder text(String value) => find.textContaining(value, findRichText: true);

void main() {
  setUpAll(loadFonts);

  testWidgets('without a workout the tab says what it will show', (tester) async {
    final app = await Harness.start(tester);
    await app.openTab('pr');
    expect(find.text(app.w.emptyTitle), findsOneWidget, reason: screenText());
    await app.tapText(app.w.toToday);
    expect(find.byKey(const Key('browse-plans')), findsOneWidget);
  });

  testWidgets('the tab shows the three lifts, their total and the line of the chosen one', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    final page = (await tester.runAsync(app.core.progress))!;
    // The numbers are the core's, as they are shown.
    expect(
      find.bySemanticsLabel(RegExp(RegExp.escape(weightText(page.estimatedTotal!.total)))),
      findsWidgets,
      reason: screenText(),
    );
    for (final lift in page.lifts.take(3)) {
      expect(
        inKey('lift-${lift.exercise.id}', text(estimateNumber(lift.estimate!.best.e1rm))),
        findsOneWidget,
      );
    }
    expect(inKey('chart-card', find.text('Squat')), findsOneWidget);
    await app.open(const Key('lift-$bench'));
    expect(inKey('chart-card', find.text('Bench Press')), findsOneWidget);
    // A swipe goes on to the next lift.
    await tester.fling(find.byKey(const Key('chart-card')), const Offset(-200, 0), 800);
    await app.settle();
    expect(inKey('chart-card', find.text('Deadlift')), findsOneWidget);

    // What was really lifted once: only the deadlift has singles, so there is no total.
    await app.tapText(app.w.lifted);
    expect(inKey('lift-$deadlift', text('190')), findsOneWidget, reason: screenText());
    expect(inKey('lift-$squat', find.text(app.w.noSingle)), findsOneWidget);
    expect(find.text(app.w.totalLifted), findsNothing);
    await app.open(const Key('lift-$squat'));
    expect(text(app.w.noSingles('145 × 5 @8')), findsOneWidget, reason: screenText());
  });

  testWidgets('a stuck lift says why, and an exercise opens its page', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    await app.show(find.byKey(const Key('stall-$bench')));
    expect(inKey('stall-$bench', find.text(app.w.stalledTitle('Bench Press'))), findsOneWidget);
    expect(inKey('stall-$bench', text(app.w.workouts(5))), findsOneWidget, reason: screenText());
    await app.open(const Key('stall-$bench'));
    expect(find.byType(LiftScreen), findsOneWidget);
    await app.back();
    await app.open(const Key('other-barbell_row'));
    expect(find.byType(LiftScreen), findsOneWidget);
  });

  testWidgets('an estimate says how it was made and opens its set', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    await app.open(const Key('estimate-source'));
    // 145 kg for 5 at RPE 8.
    expect(text('÷ 81.1% = 178.8'), findsOneWidget, reason: screenText());
    await app.open(const Key('estimate-set'));
    expect(find.byType(SummaryScreen), findsOneWidget);
    expect(text('145 × 5'), findsWidgets);
  });

  testWidgets('one lift has its records by reps, its workouts, and the formula', (tester) async {
    final app = await Harness.start(tester);
    // Without an RPE the estimate comes from the formula.
    await app.did(20, [
      bp([(100, 5, null), (90, 8, null)]),
    ]);
    await app.did(3, [
      bp([(102.5, 5, null), (110, 2, null)]),
    ]);
    await tester.runAsync(app.state.refreshHome);
    await app.settle();
    await app.openTab('pr');
    await app.open(const Key('lift-$bench'));
    await app.open(const Key('lift-details'));
    expect(find.byType(LiftScreen), findsOneWidget);
    final page = (await tester.runAsync(() => app.core.exerciseProgress(bench)))!;
    expect(text(estimateNumber(page.lift.estimate!.best.e1rm)), findsWidgets);
    await app.show(find.byKey(const Key('rep-8')));
    expect(inKey('rep-8', text('90')), findsWidgets);
    expect(inKey('rep-5', text('102.5')), findsWidgets);
    expect(find.byKey(const Key('rep-3')), findsNothing, reason: 'never done');
    await app.open(const Key('rep-2'));
    expect(find.byType(SummaryScreen), findsOneWidget);
    await app.back();

    // Another formula: every estimate follows.
    await app.open(const Key('lift-formula'));
    await app.open(const Key('formula-Lombardi'));
    expect(app.state.settings!.formula, const FormulaLombardi());
    app.state.navigator.currentState!.pop();
    await app.settle();
    final after = (await tester.runAsync(() => app.core.exerciseProgress(bench)))!;
    expect(after.lift.estimate!.best.e1rm, isNot(page.lift.estimate!.best.e1rm));
    await app.show(find.byKey(const Key('why-estimate')));
    expect(
      find.descendant(
        of: find.byType(LiftScreen),
        matching: text(estimateNumber(after.lift.estimate!.best.e1rm)),
      ),
      findsWidgets,
      reason: screenText(),
    );
  });

  testWidgets('milestones are filtered, and are new only until they were seen', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    final feed = (await tester.runAsync(app.core.milestoneFeed))!;
    final fresh = feed.where((one) => one.unread).length;
    expect(fresh, greaterThan(0));
    await app.show(text(app.w.unread(fresh)));
    await app.tapText(app.w.viewAll);
    expect(find.byType(MilestonesScreen), findsOneWidget);
    expect(find.text(app.w.milestonesOf(feed.length)), findsOneWidget, reason: screenText());
    expect(find.byKey(const Key('new-mark'), skipOffstage: false), findsWidgets);

    await app.tapText(app.w.typeLifted);
    final lifted = feed.where((one) => one.kind is! RecordKindEstimatedMax).toList();
    expect(find.text(app.w.milestonesOf(lifted.length)), findsOneWidget);
    await app.open(const Key('of-$deadlift'));
    final deadlifts = lifted.where((one) => one.exercise.id == deadlift).length;
    expect(find.text(app.w.milestonesOf(deadlifts)), findsOneWidget);
    await app.open(const Key('choose-time'));
    await app.open(const Key('time-30'));
    final recent = lifted.where((one) => one.exercise.id == deadlift && one.daysAgo <= 30).length;
    expect(recent, lessThan(deadlifts));
    expect(find.text(app.w.milestonesOf(recent)), findsOneWidget);

    // A milestone opens its lift.
    await tester.tap(find.byType(MilestoneRow).first);
    await app.settle();
    expect(find.byType(LiftScreen), findsOneWidget);
    await app.back();
    await app.back();
    // Seen: no mark is left on the tab.
    expect(find.byType(ProgressScreen), findsOneWidget);
    expect(find.byKey(const Key('new-mark'), skipOffstage: false), findsNothing);
    expect((await tester.runAsync(app.core.progress))!.unread, 0);
  });

  testWidgets('Today has a trophy while a milestone is new', (tester) async {
    final app = await Harness.start(tester);
    expect(find.byKey(const Key('new-milestones')), findsNothing);
    await app.lifter();
    await app.open(const Key('new-milestones'));
    expect(find.byType(MilestoneRow), findsWidgets, reason: screenText());
    await app.open(const Key('to-records'));
    expect(find.byType(ProgressScreen).hitTestable(), findsOneWidget);
    await app.openTab('today');
    expect(find.byKey(const Key('new-milestones')), findsNothing);
  });

  testWidgets('the cards of Today open the weeks of the program and the page of the lift', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.startFromPlans('gzclp-4day-12week', max: '100');
    await app.open(const Key('stat-cycle'));
    expect(find.byType(CalendarScreen), findsOneWidget);
    final view = tester.widget(find.byWidgetPredicate((widget) => widget is FittinSegmented));
    expect((view as FittinSegmented).value.toString(), endsWith('plan'));
    await app.back();
    // A swipe shows the next lift, a tap opens the page of the one that is shown.
    final trends = app.state.home!.trends;
    expect(trends.length, greaterThan(1));
    await tester.fling(find.byKey(const Key('stat-trend')), const Offset(-120, 0), 800);
    await app.settle();
    await app.open(const Key('stat-trend'));
    expect(tester.widget<LiftScreen>(find.byType(LiftScreen)).exercise, trends[1].exercise);
  });

  testWidgets('a record has its day, its sets with RPE and e1RM, its marks, and goes on', (
    tester,
  ) async {
    final app = await Harness.start(tester);
    Did pullUp(int reps) => ('pull_up', 'Pull-up', [(0, reps, null)]);
    await app.did(9, [
      sq([(100, 5, 8)]),
      pullUp(8),
    ]);
    final id = await app.did(2, [
      sq([(105, 5, 8)]),
      pullUp(9),
    ]);
    await tester.runAsync(app.state.refreshHome);
    await app.settle();
    await app.open(Key('recent-$id'));
    final view = (await tester.runAsync(() => app.core.workout(id)))!;
    expect(text(dateText(app.state.s, view.startedAt)), findsWidgets, reason: screenText());
    await app.show(find.byKey(const Key('set-x0s0')));
    final set = view.entries.first.sets.single;
    for (final part in ['105 × 5', '8', estimateNumber(set.e1rm!)]) {
      expect(inKey('set-x0s0', find.text(part)), findsOneWidget, reason: screenText());
    }
    expect(inKey('set-x0s0', find.byIcon(Icons.emoji_events_outlined)), findsOneWidget);
    // A set without a weight is no 0 kg.
    await app.show(find.byKey(const Key('set-x1s0')));
    expect(inKey('set-x1s0', find.text('BW × 9')), findsOneWidget);

    await app.tap(find.byTooltip(app.t('menu')));
    await app.tapText(app.t('continueThis'));
    expect(find.byType(SessionScreen), findsOneWidget);
  });

  testWidgets('a review sets days side by side, and a number opens its sets', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    await app.open(const Key('open-review'));
    // The last 28 days have the workouts of 21, 14 and 7 days ago: 5 work sets each and a
    // deadlift, of which the bench press has one set without an RPE.
    expect(inKey('review-workouts-now', find.text('3')), findsOneWidget, reason: screenText());
    expect(inKey('review-sets-now', find.text('18')), findsOneWidget, reason: screenText());
    expect(inKey('review-rated-now', find.text('15 of 18')), findsOneWidget);
    expect(inKey('review-hard-now', find.text('9')), findsOneWidget);
    await app.open(const Key('review-hard-now'));
    expect(find.byType(ReviewSetsPage), findsOneWidget);
    expect(text('145 × 5 @8'), findsOneWidget, reason: screenText());
    await app.back();

    // One exercise only.
    await app.open(const Key('review-exercise'));
    await app.open(const Key('review-$deadlift'));
    expect(inKey('review-sets-now', find.text('3')), findsOneWidget, reason: screenText());

    // Against a max of 200 kg: 180, 185 and 190 kg for 1.
    await app.tapText(ReviewStrings(app.state.s).intensity);
    await app.open(const Key('review-max'));
    for (final digit in '200'.split('')) {
      await tester.tap(find.descendant(of: find.byType(NumberPad), matching: find.text(digit)));
      await tester.pump();
    }
    await app.tapText(app.t('set'));
    expect(inKey('heavy-reps', find.text('3')), findsOneWidget, reason: screenText());
    // 1/10 + 1/7.5 + 1/5.
    expect(inKey('inol', find.text('0.43')), findsOneWidget, reason: screenText());
    await app.open(const Key('at-least-95'));
    expect(inKey('heavy-reps', find.text('1')), findsOneWidget, reason: screenText());
  });

  testWidgets('a set with a note waits to be checked, until it is marked', (tester) async {
    final app = await Harness.start(tester);
    final id = await app.did(2, [
      sq([(100, 5, 8), (100, 4, 9)]),
    ]);
    await tester.runAsync(
      () => app.core.command(
        workout: id,
        id: newId(),
        changes: const [
          ChangeNoteSet(set: 'x0s0', text: 'Slow'),
          ChangeNoteSet(set: 'x0s1', text: 'Knee'),
        ],
      ),
    );
    await tester.runAsync(app.state.refreshHome);
    await app.openTab('pr');
    await app.open(const Key('open-review'));
    final r = ReviewStrings(app.state.s);
    await app.tapText(r.queue);
    final queue = (await tester.runAsync(() => app.core.reviewQueue(const QueueFilterAll())))!;
    expect(queue.all, 2);
    expect(text('Slow'), findsOneWidget, reason: screenText());
    await app.open(Key('mark-${queue.sets.last.key}'));
    expect(find.text(r.filter(const QueueFilterAll(), 1)), findsOneWidget, reason: screenText());
    await app.open(const Key('mark-all'));
    await app.tapText(r.markAll(1));
    expect(find.text(r.queueEmpty), findsOneWidget, reason: screenText());
  });

  testWidgets('the volume of a week is made of exercises, and those of sets', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    await app.open(const Key('open-volume'));
    final weeks = (await tester.runAsync(() => app.core.volume(const VolumeByWeek())))!;
    // The newest week with a workout is chosen by its bar.
    final at = weeks.lastIndexWhere((week) => week.workouts.isNotEmpty);
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    chart.onChosen(at);
    await app.settle();
    expect(inKey('hard-sets', text('${weeks[at].all.hardSets}')), findsOneWidget);
    // The rows were done at RPE 5: they are volume, and not hard sets.
    expect(inKey('work-barbell_row', text('0')), findsWidgets, reason: screenText());
    await app.open(const Key('tonnage'));
    expect(tester.widget<BarChart>(find.byType(BarChart)).unit, 't');

    await app.open(const Key('group-LiftGroupBench'));
    expect(find.byKey(const Key('work-$bench')), findsOneWidget);
    expect(find.byKey(const Key('work-$squat')), findsNothing);
    await app.open(const Key('work-$bench'));
    expect(text('90 × 5, 5'.replaceAll(' ', '\u00a0')), findsOneWidget, reason: screenText());
    await app.open(const Key('open-lift'));
    expect(find.byType(LiftScreen), findsOneWidget);
    await app.back();
    // There is no program, so there are no weeks of one.
    await app.tapText(app.w.byPlan);
    expect(find.text(app.w.planEmpty), findsOneWidget);
  });

  testWidgets('a muscle opens the exercises that trained it, and those their sets', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    await app.open(const Key('open-muscles'));
    final week = (await tester.runAsync(() => app.core.muscleLoad(7)))!;
    expect(find.text(app.w.hardSets(week.hardSets)), findsOneWidget, reason: screenText());
    await app.tapText(app.w.weeks4);
    final month = (await tester.runAsync(() => app.core.muscleLoad(28)))!;
    expect(month.hardSets, greaterThan(week.hardSets));
    expect(find.text(app.w.hardSets(month.hardSets)), findsOneWidget);

    // The thigh on the drawing from the front.
    final body = find.byKey(const Key('body-front'));
    final size = tester.getSize(body);
    final region = BodyShapes.regions(BodySide.front)
        .firstWhere((region) => region.muscle == const MuscleQuadriceps());
    final parts = region.path.getBounds();
    final fit = BodyFit(size);
    final left = fit.toCanvas(parts);
    final spot = Offset(left.left + left.width * 0.18, left.center.dy);
    expect(BodyShapes.regionAt(BodySide.front, spot, size)?.muscle, const MuscleQuadriceps());
    await tester.tapAt(tester.getTopLeft(body) + spot);
    await app.settle();
    expect(find.text(app.w.muscle(const MuscleQuadriceps())), findsWidgets);
    await app.open(const Key('part-$squat'));
    expect(text('145 × 5'.replaceAll(' ', '\u00a0')), findsOneWidget, reason: screenText());
    app.state.navigator.currentState!.pop();
    await app.settle();

    // One view large, and back.
    await app.open(const Key('view-back'));
    expect(find.byKey(const Key('body-front')), findsNothing);
    await app.open(const Key('all-views'));
    expect(find.byKey(const Key('body-front')), findsOneWidget);
  });

  testWidgets('sets of an exercise without known muscles are counted and said', (tester) async {
    final app = await Harness.start(tester);
    await app.did(0, [
      sq([(100, 5, 8)]),
      ('mine', 'My machine', [(40, 10, null), (40, 10, null)]),
    ]);
    await app.openTab('pr');
    await app.open(const Key('open-muscles'));
    final load = (await tester.runAsync(() => app.core.muscleLoad(7)))!;
    expect(load.unknown, 2);
    await app.show(find.text(app.w.unknownSets(2)));
    expect(find.text(app.w.unknownSets(2)), findsOneWidget);
  });

  testWidgets('the calendar shows the workouts of a day and of a week', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.did(0, [
      sq([(100, 5, 7)]),
    ]);
    await app.openTab('pr');
    await app.open(const Key('open-calendar'));
    final now = DateTime.now();
    final cards = (await tester.runAsync(app.core.history))!;
    // Today is the newest day with a workout, and is shown already.
    expect(find.byKey(Key('workout-${cards.first.id}')), findsOneWidget, reason: screenText());
    // 70 days ago, some months back.
    final first = at(cards.last.startedAt);
    for (var m = DateTime(now.year, now.month); m.isAfter(first);) {
      await app.open(const Key('month-before'));
      m = DateTime(m.year, m.month - 1);
    }
    expect(find.text(monthText(app.state.s, first.year, first.month)), findsOneWidget);
    await app.open(Key('day-${first.year}-${first.month}-${first.day}'));
    await app.show(find.byKey(Key('workout-${cards.last.id}')));
    await app.open(Key('workout-${cards.last.id}'));
    expect(find.byType(SummaryScreen), findsOneWidget);
    await app.back();
    await app.open(const Key('to-today'));
    expect(find.text(monthText(app.state.s, now.year, now.month)), findsOneWidget);

    await app.tapText(app.w.weeks8);
    await app.open(const Key('week-0'));
    await app.open(const Key('week-7'));
    expect(find.byKey(Key('workout-${cards.first.id}')), findsOneWidget);
  });

  testWidgets('a day of the calendar has its cardio too, and opens it', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.did(0, [
      sq([(100, 5, 7)]),
    ]);
    await app.ran('today', 0, km: 5);
    // Before the first workout: a day with nothing else.
    await app.ran('alone', 100, activity: 'cardio:boxing');
    await app.openTab('pr');
    await app.open(const Key('open-calendar'));
    final now = DateTime.now();
    Finder cell(DateTime day) => find.byKey(Key('day-${day.year}-${day.month}-${day.day}'));
    Finder mark(DateTime day) => find.descendant(of: cell(day), matching: find.byType(DayMark));
    expect(tester.widget<DayCell>(cell(now)).fill, isNotNull);
    expect(mark(now), findsOneWidget);
    // Both cards of the day, the workout first.
    final strength = find.byType(WorkoutRow);
    final cardio = find.byKey(const Key('cardio-card'));
    await app.show(cardio);
    expect(tester.getTopLeft(cardio).dy, greaterThan(tester.getBottomLeft(strength).dy));
    expect(inKey('cardio-today', text('5.00 km')), findsOneWidget, reason: screenText());
    expect(inKey('cardio-today', text('30:00')), findsOneWidget);
    await app.open(const Key('cardio-today'));
    expect(find.byType(CardioRecordScreen), findsOneWidget);
    await app.back();

    final then = DateTime(now.year, now.month, now.day - 100);
    for (var m = DateTime(now.year, now.month); m.isAfter(then);) {
      await app.open(const Key('month-before'));
      m = DateTime(m.year, m.month - 1);
    }
    expect(tester.widget<DayCell>(cell(then)).fill, isNull);
    expect(mark(then), findsOneWidget);
    // It is the newest day of its month or not; tapped, it has only its cardio.
    await app.open(Key('day-${then.year}-${then.month}-${then.day}'));
    expect(find.byKey(const Key('cardio-alone')), findsOneWidget, reason: screenText());
    expect(find.byType(WorkoutRow), findsNothing);
    expect(find.text(app.w.restDay), findsNothing);

    // The newest week shows the cardio of its days.
    await app.tapText(app.w.weeks8);
    await app.show(find.byKey(const Key('cardio-today')));
  });

  testWidgets('the volume of cardio, and that of everything in one list', (tester) async {
    final app = await Harness.start(tester);
    await app.did(0, [
      sq([(100, 5, 7), (100, 5, 8)]),
    ]);
    await app.openTab('pr');
    await app.open(const Key('open-volume'));
    await app.tapText(app.w.cardio);
    expect(find.text(app.w.cardioEmptyTitle), findsOneWidget, reason: screenText());
    await app.back();
    await app.ran('run', 0, km: 5.3);
    await app.ran('box', 0, activity: 'cardio:boxing');
    await app.ran('before', 7, km: 8.5);
    await app.open(const Key('open-volume'));

    await app.tapText(app.w.cardio);
    // Two half hours this week, one of them with a distance.
    expect(inKey('cardio-volume', text('1:00:00')), findsOneWidget, reason: screenText());
    expect(inKey('cardio-volume', text('5.3')), findsWidgets);
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    expect(chart.bars.map((bar) => bar.value), [30, 60]);
    await app.show(find.byKey(const Key('cardio-box')));
    expect(find.byKey(const Key('cardio-before')), findsNothing);
    chart.onChosen(0);
    await app.settle();
    expect(find.byKey(const Key('cardio-box')), findsNothing);
    await app.open(const Key('cardio-before'));
    expect(find.byType(CardioRecordScreen), findsOneWidget);
    await app.back();

    await app.tapText(app.w.allKinds);
    expect(inKey('total-strength', text(app.w.hardSets(2))), findsOneWidget, reason: screenText());
    expect(inKey('total-cardio', text(app.w.activitiesOf(2))), findsOneWidget);
    expect(inKey('total-cardio', text('1:00:00')), findsOneWidget);
    expect(find.byKey(const Key('cardio-run')), findsOneWidget);
    expect(find.byType(WorkoutRow), findsOneWidget);
    await app.open(const Key('week-before'));
    expect(inKey('total-cardio', text('8.5 km')), findsOneWidget, reason: screenText());
    expect(find.byType(WorkoutRow), findsNothing);
    await app.open(const Key('cardio-before'));
    expect(find.byType(CardioRecordScreen), findsOneWidget);
    await app.back();
    await app.open(const Key('week-after'));
    expect(find.byType(WorkoutRow), findsOneWidget);
  });

  testWidgets('on a Monday the volume opens on last week, and says so', (tester) async {
    late _Monday monday;
    final app = await Harness.start(tester, wrap: (real) => monday = _Monday(real));
    await app.did(0, [
      sq([(100, 5, 7)]),
    ]);
    await app.openTab('pr');
    final w = app.w;
    final span = w.span(_Monday.before.$1, _Monday.before.$2);
    String chosen() => tester.widget<Text>(find.byKey(const Key('chosen-week'))).data!;
    monday.on = true;
    await app.open(const Key('open-volume'));
    expect(chosen(), span, reason: screenText());
    expect(inKey('hard-sets', text('12')), findsOneWidget);
    // This week is one tap away on the bars.
    tester.widget<BarChart>(find.byType(BarChart)).onChosen(1);
    await app.settle();
    expect(chosen(), w.thisWeek);
    expect(find.text(w.nothingThisWeek), findsOneWidget);

    await app.tapText(w.cardio);
    expect(chosen(), span, reason: screenText());
    expect(find.byKey(const Key('cardio-run')), findsOneWidget);
    await app.tapText(w.allKinds);
    expect(chosen(), span);
    expect(inKey('total-cardio', text('30:00')), findsOneWidget, reason: screenText());
    await app.open(const Key('week-after'));
    expect(chosen(), w.thisWeek);
  });

  testWidgets('all lifts have a page with the last 30 days', (tester) async {
    final app = await Harness.start(tester);
    await app.lifter();
    await app.openTab('pr');
    final page = (await tester.runAsync(app.core.progress))!;
    await app.tapText(app.w.allLifts(4));
    expect(text(page.overview.mostImproved!.exercise.name), findsWidgets);
    await app.open(const Key('lift-barbell_row'));
    expect(find.byType(LiftScreen), findsOneWidget);
  });

  testWidgets('a page that cannot be read says so and tries again', (tester) async {
    late _Failing failing;
    final app = await Harness.start(tester, wrap: (real) => failing = _Failing(real));
    failing.on = true;
    await app.openTab('pr');
    expect(find.text(app.w.failedTitle), findsOneWidget, reason: screenText());
    failing.on = false;
    await app.tapText(app.t('retry'));
    expect(find.text(app.w.emptyTitle), findsOneWidget, reason: screenText());
  });

  test('every kind of the core has words of its own', () {
    for (final language in ['en', 'zh']) {
      final w = ProgressStrings(Strings(language));
      final groups = variants(LiftGroup.bincodeDeserialize);
      expect({for (final group in groups) w.group(group)}, hasLength(4));
      final formulas = variants(Formula.bincodeDeserialize);
      expect(formulas, hasLength(7));
      expect({for (final one in formulas) w.formulaName(one)}, hasLength(7));
      expect({for (final one in formulas) w.formulaHelp(one)}, hasLength(7));
      final muscles = variants(Muscle.bincodeDeserialize);
      expect({for (final muscle in muscles) w.muscle(muscle)}, hasLength(muscles.length));
      expect(muscles.map(w.muscle), everyElement(isNotEmpty));
    }
  });

  for (final language in ['en', 'zh']) {
    testWidgets('fits 320 × 640 at text scale 1.3: $language', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await Harness.start(tester, language: language, size: const Size(320, 640));
      Future<void> through(String where) async {
        expectTargets(tester, where);
        final page = find.byType(Scrollable).hitTestable().first;
        for (var i = 0; i < 12; i++) {
          await tester.drag(page, const Offset(0, -260), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 400));
          expectTargets(tester, where);
        }
        await app.settle();
      }

      await app.openTab('pr');
      await through('empty');
      await app.lifter();
      await app.ran('run', 0, km: 12.5);
      await app.ran('box', 1, activity: 'cardio:boxing');
      await through('records');
      await app.show(find.text(app.w.lifted));
      await app.tapText(app.w.lifted);
      await through('lifted');
      await app.open(const Key('lift-details'));
      await through('lift');
      await app.show(find.byKey(const Key('why-estimate')));
      await app.open(const Key('why-estimate'));
      expectTargets(tester, 'estimate');
      await app.open(const Key('estimate-formula'));
      expectTargets(tester, 'formula');
      await app.back();
      await app.back();
      for (final (key, choices) in [
        ('open-volume', [app.w.byPlan, app.w.cardio, app.w.allKinds]),
        ('open-muscles', [app.w.weeks4]),
        ('open-days', [app.w.weeks8]),
      ]) {
        await app.open(Key(key));
        await through(key);
        for (final choice in choices) {
          await app.show(find.text(choice));
          await app.tapText(choice);
          await through('$key, $choice');
        }
        await app.back();
      }
      final r = ReviewStrings(app.state.s);
      await app.open(const Key('open-review'));
      await through('review');
      await app.show(find.text(r.intensity));
      await app.tapText(r.intensity);
      await app.open(const Key('review-exercise'));
      await app.open(const Key('review-$squat'));
      await through('review, intensity');
      await app.show(find.text(r.queue));
      await app.tapText(r.queue);
      await through('review, queue');
      await app.back();
      await app.show(find.text(app.w.viewAll));
      await app.tapText(app.w.viewAll);
      await through('milestones');
      await app.back();
      await app.tapText(app.w.allLifts(4));
      await through('lifts');
    });
  }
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

/// The weeks of the volume as they are on Monday, 28 December 2026: training last week, and
/// nothing yet in this one.
class _Monday implements CoreChannel {
  _Monday(this.real);

  final CoreChannel real;
  bool on = false;

  static const before = (
    Date(year: 2026, month: 12, day: 21),
    Date(year: 2026, month: 12, day: 27),
  );
  static const now = (Date(year: 2026, month: 12, day: 28), Date(year: 2027, month: 1, day: 3));

  static VolumeWeek _strength((Date, Date) days, int sets) {
    final all = Work(volume: kg(500.0 * sets), hardSets: sets);
    final none = Work(volume: kg(0), hardSets: 0);
    return VolumeWeek(
      first: days.$1,
      last: days.$2,
      current: days == now,
      workouts: [if (sets > 0) 'w'],
      all: all,
      squat: all,
      bench: none,
      deadlift: none,
      other: none,
      exercises: const [],
    );
  }

  static CardioWeekView _cardio((Date, Date) days, {required bool ran}) => CardioWeekView(
    first: days.$1,
    last: days.$2,
    current: days == now,
    total: CardioWeek(activities: ran ? 1 : 0, seconds: ran ? 1800 : 0),
    cards: [
      if (ran)
        CardioCard(
          id: 'run',
          activity: 'cardio:running',
          name: 'Running',
          icon: const CardioIconRun(),
          tempo: const TempoPerKm(),
          at: DateTime(2026, 12, 23, 18).millisecondsSinceEpoch.toDouble(),
          seconds: 1800,
          source: const CardioSourceManual(),
        ),
    ],
  );

  @override
  Future<Uint8List> send(Uint8List request) async =>
      switch (on ? Request.bincodeDeserialize(request) : null) {
        RequestVolume() => ResponseVolume(
          value: [_strength(before, 12), _strength(now, 0)],
        ).bincodeSerialize(),
        RequestCardioWeeks() => ResponseCardioWeeks(
          value: [_cardio(before, ran: true), _cardio(now, ran: false)],
        ).bincodeSerialize(),
        _ => real.send(request),
      };

  @override
  Future<void> close() => real.close();
}
