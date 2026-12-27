/// The sets a number is made of, workout by workout: opened from the volume and the muscles.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'progress_strings.dart';
import 'progress_widgets.dart';
import 'reads.dart';

Future<void> showWorkSets(
  BuildContext context, {
  required ExerciseName exercise,
  required List<String> workouts,
  required String eyebrow,
  required VoidCallback onLift,
}) {
  final page = context;
  return showFittinSheet<void>(
    context,
    title: exercise.name,
    eyebrow: eyebrow,
    builder: (context) => _WorkSets(
      exercise: exercise,
      workouts: workouts,
      onWorkout: (workout) {
        Navigator.of(context).pop();
        openWorkout(page, workout);
      },
      onLift: () {
        Navigator.of(context).pop();
        onLift();
      },
    ),
  );
}

class _WorkSets extends StatefulWidget {
  const _WorkSets({
    required this.exercise,
    required this.workouts,
    required this.onWorkout,
    required this.onLift,
  });

  final ExerciseName exercise;
  final List<String> workouts;
  final ValueChanged<String> onWorkout;
  final VoidCallback onLift;

  @override
  State<_WorkSets> createState() => _WorkSetsState();
}

class _WorkSetsState extends State<_WorkSets> with Reads<List<ExerciseDay>, _WorkSets> {
  @override
  Future<List<ExerciseDay>> ask(Core core) => core.workSets(widget.exercise.id, widget.workouts);

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final days = answer;
    if (days == null) {
      return PageState(
        failed: failed,
        onRetry: read,
        skeleton: const [
          SkeletonCard(lines: [0.5, 0.8], leading: true),
        ],
      );
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RowsCard(
            children: [
              for (final day in days)
                ExerciseDayRow(day: day, onTap: () => widget.onWorkout(day.workout)),
            ],
          ),
          const SizedBox(height: Space.x4),
          SecondaryButton(
            key: const Key('open-lift'),
            label: w.details(widget.exercise.name),
            height: Targets.min,
            onPressed: widget.onLift,
          ),
        ],
      ),
    );
  }
}

/// The sets of an exercise in one workout: the day, the sets by weight, the best estimate.
class ExerciseDayRow extends StatelessWidget {
  const ExerciseDayRow({super.key, required this.day, required this.onTap, this.unit});

  final ExerciseDay day;
  final VoidCallback onTap;
  final WeightUnit? unit;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = ProgressStrings(s);
    final t = context.tokens;
    final type = context.type;
    final timed = day.sets.any((set) => set.timed);
    final sets = timed
        ? [for (final set in day.sets) w.done(set.done, timed: true)]
        : shortSets(s, [for (final set in day.sets) set.done]);
    return ListRow(
      leading: DayBlock(day.at),
      // A set never breaks inside.
      title: sets.map((text) => text.replaceAll(' ', '\u00a0')).join(s.zh ? '，' : ' · '),
      titleStyle: type.numInline.copyWith(fontSize: 16),
      mark: false,
      sub: [
        workoutTitle(s, day.title),
        if (day.volume.value > 0) volumeText(day.volume),
      ].join(' · '),
      trailing: day.e1rm == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                BigNum(
                  estimateNumber(day.e1rm!),
                  unit: unitText(day.e1rm!.unit),
                  size: NumSize.inline,
                  color: day.milestone ? t.accent : null,
                ),
                const SizedBox(height: 2),
                Text('e1RM', style: type.label.copyWith(fontSize: 11, color: t.fgMuted)),
              ],
            ),
      onTap: onTap,
    );
  }
}
