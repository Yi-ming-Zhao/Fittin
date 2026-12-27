import 'package:fittin/app/preview.dart';
import 'package:fittin/design/design.dart';
import 'package:fittin/features/progress/progress_strings.dart';
import 'package:fittin/features/progress/review_strings.dart';
import 'package:fittin/features/summary/summary_strings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

/// The PR tab and every page behind it.
void main() {
  shots('progress', (s) async {
    final app = s.app;
    final w = ProgressStrings(app.state.s);
    Future<void> open(Key key) => app.tap(find.byKey(key));
    Future<void> back() async {
      app.state.navigator.currentState!.pop();
      await app.settle(frames: const Duration(milliseconds: 800));
    }

    await open(const Key('new-milestones'));
    await s.picture('today-trophy');
    await back();
    await app.openTab('pr');
    await s.picture('pr', tall: 1900);
    await app.tapText(w.lifted);
    await s.picture('pr-lifted');
    await app.tapText(w.estimated);

    await open(const Key('lift-details'));
    await s.picture('lift', tall: 2300);
    await open(const Key('why-estimate'));
    await s.picture('why');
    await back();
    await back();

    await app.tapText(w.viewAll);
    await s.picture('milestones', tall: 1200);
    await back();
    final page = (await s.tester.runAsync(app.core.progress))!;
    await app.tapText(w.allLifts(page.lifts.length + page.others.length));
    await s.picture('lifts', tall: 1200);
    await back();

    await open(const Key('open-volume'));
    await s.picture('volume', tall: 1100);
    await app.tapText(w.byPlan);
    await open(const Key('tonnage'));
    await s.picture('volume-plan', tall: 1100);
    await app.tapText(w.cardio);
    // Last week: on a Monday this one is empty.
    final chart = s.tester.widget<BarChart>(find.byType(BarChart));
    chart.onChosen(chart.bars.length - 2);
    await s.picture('volume-cardio', tall: 1000);
    await app.tapText(w.allKinds);
    await open(const Key('week-before'));
    await s.picture('volume-all', tall: 1100);
    await back();

    await open(const Key('open-muscles'));
    await s.picture('muscles', tall: 1500);
    await back();

    final r = ReviewStrings(app.state.s);
    await open(const Key('open-review'));
    await s.picture('review', tall: 1000);
    await open(const Key('review-hard-now'));
    await s.picture('review-sets');
    await back();
    await open(const Key('review-exercise'));
    await open(const Key('review-squat'));
    await app.tapText(r.intensity);
    await open(const Key('review-max'));
    for (final digit in '175'.split('')) {
      await s.tester.tap(find.descendant(of: find.byType(NumberPad), matching: find.text(digit)));
    }
    await app.tapText(app.t('set'));
    await s.picture('review-intensity', tall: 1300);
    await app.tapText(r.queue);
    await s.picture('review-queue', tall: 1000);
    await back();

    await open(const Key('open-days'));
    await s.picture('calendar', tall: 1100);
    await app.tapText(w.weeks8);
    await s.picture('calendar-weeks', tall: 1100);
    await back();
  });

  shots('progress', (s) async {
    await s.app.openTab('pr');
    await s.picture('new-lifter');
  }, demo: Demo.empty);

  shots('history', (s) async {
    final app = s.app;
    Future<void> back() async {
      app.state.navigator.currentState!.pop();
      await app.settle(frames: const Duration(milliseconds: 800));
    }

    final newest = (await s.tester.runAsync(app.core.history))!.first.id;
    await app.openHistory();
    await s.picture('history', tall: 1400);
    await back();
    await app.tap(find.byKey(Key('recent-$newest')));
    await s.picture('record', tall: 1700);
    await app.tap(find.byTooltip(app.t('menu')));
    await s.picture('record-menu');
    await app.tapText(app.state.s.su('when'));
    await s.picture('record-when');
    await back();
    await app.tap(find.byTooltip(app.t('menu')));
    await app.tapText(app.state.s.su('putAway'));
    await s.picture('record-delete');
  });
}
