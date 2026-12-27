import 'package:fittin/app/preview.dart';
import 'package:fittin/features/plans/editor/editor_strings.dart';
import 'package:fittin/features/plans/plan_editor_screen.dart';
import 'package:fittin/features/plans/plans_api.dart';
import 'package:fittin/features/plans/year_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'shots.dart';

extension on Harness {
  Future<void> scroll(double by) async {
    await tester.drag(find.byKey(const Key('editor-page')).last, Offset(0, -by));
    await settle();
  }

  Future<void> closeSheet() async {
    await tester.tapAt(const Offset(20, 20));
    await settle();
  }

  Future<void> tapKey(String key) async {
    final finder = find.byKey(Key(key));
    // A list builds what is far down only when it is scrolled there.
    await show(finder);
    await tap(finder.last);
  }
}

/// The plan editor, the start of a plan, sharing and training without a plan.
void main() {
  shots('editor', (s) async {
    await s.app.openTab('plans');
    final context = s.tester.element(find.byKey(const Key('plan-filter')));
    final gzclp = (await s.tester.runAsync(s.app.core.programs))!
        .firstWhere((p) => p.id.contains('gzclp'));
    if (!context.mounted) return;
    openPlanEditor(context, program: gzclp);
    await s.picture('1-plan');
    await s.app.scroll(500);
    await s.picture('2-plan-end');
    await s.app.scroll(-900);
    await s.app.tapKey('week-options');
    await s.picture('3-week');
    await s.tester.tapAt(const Offset(20, 20));
    await s.app.settle();
    await s.app.tapKey('day-card-1');
    await s.picture('4-day');
    await s.app.tap(find.text(s.app.state.s.zh ? '文字' : 'Text').last);
    await s.picture('4b-day-text');
    await s.app.tap(find.text(s.app.state.s.es('asList')).last);
    await s.app.tapKey('slot-card-1');
    await s.picture('5-exercise');
    await s.app.tapKey('cell-0-weight');
    await s.picture('6-keys');
    await s.app.tapKey('keys-hide');
    await s.app.tap(find.text(s.app.state.s.zh ? '文字' : 'Text').last);
    await s.picture('7-text');
    await s.tester.enterText(find.byKey(const Key('plan-text')), '1x1 @8, 4x3 -10%, 3xx8');
    await s.picture('8-text-wrong');
    await s.tester.enterText(
      find.byKey(const Key('plan-text')),
      'wu 1x5 50%, 1x1 @8, 4x3 -10% > 8 -25%',
    );
    await s.app.settle();
    await s.app.tap(find.text(s.app.state.s.zh ? '表格' : 'Table').last);
    await s.picture('9-table');
    await s.app.tapKey('drops-2');
    await s.picture('9b-drops');
    await s.app.closeSheet();
    await s.app.scroll(400);
    await s.picture('10-exercise-end');
    await s.app.tapKey('pattern-card');
    await s.picture('11-pattern');
  }, demo: Demo.empty);

  shots('plan-flows', (s) async {
    await s.picture('01-today');
    await s.app.tapKey('today-share');
    await s.picture('02-share');
    await s.app.closeSheet();
    await s.app.tapKey('choose-day');
    await s.picture('03-days');
    await s.app.tapKey('skip-day');
    await s.picture('04-skip');
    await s.app.tapText(s.app.t('cancel'));
    await s.app.tapKey('free-training');
    await s.picture('05-pick');
    for (final exercise in ['bench_press', 'pull_up', 'dumbbell_curl', 'plank']) {
      final row = find.byKey(Key('exercise-$exercise'));
      if (row.evaluate().isEmpty) await s.app.show(row);
      if (row.evaluate().isNotEmpty) await s.app.tap(row.first);
    }
    await s.picture('06-picked');
    await s.app.tapKey('pick-done');
    await s.picture('07-free');
    await s.app.tapKey('header-back');
    await s.app.openTab('plans');
    final jacked = (await s.tester.runAsync(s.app.core.programs))!
        .firstWhere((p) => p.id.contains('jacked'));
    await s.app.tap(find.byKey(Key('plan-${jacked.id}')));
    await s.app.tapKey('plan-start');
    await s.picture('08-maxes');
    for (var i = 0; i < 12 && find.byKey(const Key('review-start')).evaluate().isEmpty; i++) {
      await s.app.tapKey('max-next');
    }
    await s.picture('09-review');
    await s.tester.drag(find.byType(Scrollable).last, const Offset(0, -520));
    await s.picture('10-review-more');
    final row = find.byKey(const Key('review-1-3'));
    if (row.evaluate().isNotEmpty) {
      await s.app.tap(row);
      await s.picture('11-weight');
      await s.app.closeSheet();
    }
    await s.app.tapKey('header-back');
    await s.app.closeSheet();
    await s.app.tapKey('header-back');
    final home = s.app.state.home!.run!;
    s.app.state.showHome((await s.tester.runAsync(() => s.app.core.endRun(home.id)))!);
    await s.app.settle();
    await s.app.tap(find.byKey(Key('plan-${home.programId}')));
    await s.picture('12-stopped');
    await s.app.tapKey('plan-more');
    await s.picture('13-more');
    await s.app.closeSheet();
    await s.app.tapKey('header-back');
    await s.app.tapKey('plan-paste');
    await s.picture('14-paste');
    final code = (await s.tester.runAsync(() => s.app.core.shareProgram(jacked.id)))!;
    await s.tester.enterText(find.byKey(const Key('import-code')), code.text);
    await s.picture('15-preview');
    await s.tester.enterText(find.byKey(const Key('import-code')), 'hello');
    await s.picture('16-not-a-code');
  });

  shots('year', (s) async {
    await s.app.openTab('plans');
    final run = s.app.state.home!.run!;
    await s.app.tap(find.byKey(Key('plan-${run.programId}')));
    await s.app.tapKey('plan-year');
    await s.picture('1-empty');
    await s.app.tapText(s.app.state.s.ys('addPhase'));
    await s.picture('2-phase');
    await s.app.tapKey('year-save');
    await s.app.tapKey('year-recovery');
    await s.app.tapKey('year-save');
    await s.app.tapKey('year-add');
    await s.app.tapKey('year-content');
    await s.picture('3-plans');
    await s.app.tap(find.byKey(const Key('year-program-gzclp-4day-12week')));
    await s.app.tapKey('year-save');
    await s.picture('4-year', tall: 1300);
    await s.app.tapKey('year-phase-2');
    await s.picture('5-options');
    await s.app.tapKey('year-start');
    await s.app.tapKey('month-after');
    await s.app.tap(
      find
          .byWidgetPredicate((w) => '${w.key}'.contains('pick-') && '${w.key}'.contains("-28'"))
          .last,
    );
    await s.picture('6-move', tall: 1000);
  });
}
