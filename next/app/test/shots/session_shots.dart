import 'package:fittin/app/preview.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/session/card_stack.dart';
import 'package:fittin/widgets/set_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shots.dart';

extension on Shooter {
  /// The app's clock goes on by [time]; what counts on the screen follows at once.
  Future<void> later(Duration time) async {
    final now = app.state.nowMs;
    app.state.nowMs = () => now() + time.inMilliseconds;
    await tester.pump(const Duration(seconds: 1));
    await app.settle();
  }

  Future<void> close() async {
    await tester.tapAt(const Offset(20, 40));
    await app.settle();
  }

  /// A line of the sheet behind the dock's More.
  Future<void> line(String text) async {
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tapText(text);
  }

  Future<void> back() => app.tap(find.byTooltip(app.t('back')).last);

  /// Adds the exercise [id] and goes to its first set, at [weight].
  Future<void> add(String id, String name, String? weight) async {
    await line(app.t('addExercise'));
    await app.searchExercise(name);
    await app.tap(find.byKey(Key('exercise-$id')));
    await tester.pump(const Duration(seconds: 4));
    await app.settle();
    if (weight != null) {
      await app.tap(find.byKey(const Key('weight-row')));
      await app.pad(weight);
    }
    for (var i = 0; i < 8; i++) {
      await app.tap(
        find.descendant(
          of: find.byKey(const Key('reps-steps')),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
    }
  }
}

/// The session: a set before, during and after, both rests, every sheet and both ways to
/// log; and the summary with its share picture.
void main() {
  shots('session', (s) async {
    final app = s.app;
    await app.tap(find.byKey(const Key('start-day')));
    await s.picture('warm-up');
    final sets = app.session.view!.entries.first.sets;
    app.session.pick(sets.firstWhere((set) => set.role is RoleWork).id);
    await app.settle();
    await s.picture('work');
    await app.tap(find.byKey(const Key('weight-row')));
    await s.picture('pad');
    await app.pad('102.5');
    await s.picture('offer');
    await app.tap(find.byTooltip(app.t('onlyThis')));
    await app.tap(find.byKey(const Key('done')));
    await s.later(const Duration(seconds: 84));
    await s.picture('rest-within');
    await app.rate(8);
    await s.picture('rated');
    await app.tap(find.byKey(const Key('rest')));
    await s.picture('rest-sheet');
    await s.close();
    await s.later(const Duration(seconds: 121));
    await s.picture('rest-over');
    await app.tap(find.byKey(const Key('rest')));
    await s.picture('rest-sheet-over');
    await app.tap(find.byKey(const Key('rest-pause')));
    await s.picture('rest-paused');
    await app.tap(find.byKey(const Key('rest-pause')));
    await s.close();
    // A small phone has no room for the bar on a work set.
    if (find.byKey(const Key('drawing')).evaluate().isNotEmpty) {
      await app.tap(find.byKey(const Key('drawing')));
      await s.picture('plates');
      await s.close();
    }
    await app.tap(find.byKey(const Key('weight-row')));
    await app.pad('1025');
    await s.picture('pad-unusual');
    await app.tap(find.byKey(const Key('pad-instead')));
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tap(find.byKey(const Key('rate-first')));
    await s.picture('habits');
    await s.close();
    await app.tap(find.byKey(const Key('dock-more')));
    await s.picture('set-sheet', tall: 1200);
    await app.tap(find.byKey(const Key('set-drops')));
    await app.tap(find.byKey(const Key('drop-add')));
    await app.pad('80');
    await app.pad('8');
    await s.picture('drops');
    await app.tap(find.byKey(const Key('drops-save')));
    await app.tap(find.byKey(const Key('dock-more')));
    await app.tap(find.byKey(const Key('set-saw')));
    await app.tap(find.byKey(const Key('saw-helped')));
    await s.picture('how-it-went');
    await app.tap(find.byKey(const Key('saw-save')));
    await app.swipe(SwipeDirection.right);
    await s.picture('done');
    final amrap = [
      for (final entry in app.session.view!.entries)
        for (final set in entry.sets)
          if (set.planned?.reps is RepsAmrap) set.id,
    ];
    if (amrap.isNotEmpty) {
      app.session.pick(amrap.first);
      await app.settle();
      await s.picture('amrap');
    }
    await s.line(app.state.s.ss('modeClassic'));
    await s.close();
    await s.picture('list');
  });

  shots('session', demo: Demo.open, (s) async {
    final app = s.app;
    await app.tap(find.byKey(const Key('continue-workout')));
    await s.picture('open');
    await app.tap(find.byKey(const Key('exercise-title')));
    await s.picture('exercises');
    await s.close();
    await s.line(app.t('addExercise'));
    await s.picture('picker');
    await s.back();
    await app.more('replace');
    await s.picture('swap');
    await s.back();
    await s.line(app.state.s.ss('convertLine'));
    await s.picture('convert');
    await s.close();
    await s.add('one_arm_dumbbell_row', 'dumbbell row', '22.5');
    await s.picture('dumbbell');
    await s.add('leg_press', 'leg press', '120');
    await s.picture('machine');
    await s.add('pull_up', 'pull-up', null);
    await s.picture('bodyweight');
    await app.tap(find.byKey(const Key('finish')));
    await s.picture('finish');
    await app.tap(find.byKey(const Key('finish-yes')));
    await s.picture('summary', tall: 1700);
    await app.tap(find.byKey(const Key('share')));
    await s.picture('share');
  });

  // A plan with a target RPE, rated before it is seen.
  shots('session', demo: Demo.empty, (s) async {
    final app = s.app;
    app.state.setRatesFirst(true);
    await app.startProgram(id: 'tsa');
    await app.tap(find.byKey(const Key('start-day')));
    final set = app.session.view!.entries
        .expand((entry) => entry.sets)
        .firstWhere((set) => set.role is RoleWork && set.planned?.rpe != null);
    app.session.pick(set.id);
    await app.settle();
    await s.picture('rate-first');
    await app.rate(8);
    await s.picture('rate-first-rated');
  });

  // How the lifter sets up here, and more plates than a bar holds.
  shots('session', demo: Demo.empty, (s) async {
    final app = s.app;
    await app.startProgram(max: 100);
    await app.tap(find.byKey(const Key('start-day')));
    await s.line(app.state.s.ss('setup'));
    await s.picture('setup');
    await s.tester.enterText(find.byType(TextField), 'Rack 14, safeties 6');
    await app.tapText(app.state.s.ss('setupSave'));
    await s.tester.runAsync(() async {
      final gym = (await app.core.gyms()).first;
      await app.core.saveGym(
        gym.id,
        GymForm(
          name: gym.form.name,
          collarEach: gym.form.collarEach,
          bars: gym.form.bars,
          mainBar: gym.form.mainBar,
          plates: const [PlatePairs(plate: Weight(value: 20, unit: WeightUnitKg()), pairs: 30)],
          dumbbells: gym.form.dumbbells,
          kettlebells: gym.form.kettlebells,
        ),
      );
    });
    await app.tap(find.byKey(const Key('weight-row')));
    await app.pad('860');
    await s.picture('too-many-plates');
    await app.tap(find.byKey(const Key('drawing')));
    await s.picture('too-many-plates-sheet');
  });
}
