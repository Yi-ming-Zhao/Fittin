/// Which muscles the training reached (1.6 anatomy map): 7 or 28 days, on the body and as a
/// list. A muscle opens the exercises behind its number, and those open their sets.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'body_map.dart';
import 'body_shapes.dart';
import 'lift_screen.dart';
import 'progress_strings.dart';
import 'progress_widgets.dart';
import 'reads.dart';
import 'work_sets_sheet.dart';

class MusclesScreen extends StatefulWidget {
  const MusclesScreen({super.key});

  @override
  State<MusclesScreen> createState() => _MusclesScreenState();
}

class _MusclesScreenState extends State<MusclesScreen> with Reads<MuscleLoad, MusclesScreen> {
  int _days = 7;
  BodySide? _large;

  @override
  Future<MuscleLoad> ask(Core core) => core.muscleLoad(_days);

  void _open(MuscleLoad load, Muscle muscle) {
    final w = ProgressStrings(context.appRead.s);
    final found = load.muscles.where((one) => one.muscle == muscle).firstOrNull;
    final page = context;
    showFittinSheet<void>(
      context,
      eyebrow: '${w.muscles} · ${w.inDays(_days)}',
      title: w.muscle(muscle),
      builder: (sheet) => _MuscleBody(
        sets: found,
        days: _days,
        onExercise: (one) {
          Navigator.of(sheet).pop();
          showWorkSets(
            page,
            exercise: one.exercise,
            workouts: load.workouts,
            eyebrow: '${w.muscle(muscle)} · ${w.inDays(_days)}',
            onLift: () => Navigator.of(page)
                .push(MaterialPageRoute<void>(builder: (_) => LiftScreen(exercise: one.exercise))),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final load = answer;
    return PageScaffold(
      key: const Key('muscles-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: w.training, title: w.muscles, bottom: Space.x4),
        FittinSegmented<int>(
          value: _days,
          options: [(7, w.week7), (28, w.weeks4)],
          onChanged: (days) {
            setState(() => _days = days);
            read();
          },
        ),
        const SizedBox(height: Space.x4),
        if (load == null)
          PageState(
            failed: failed,
            onRetry: read,
            skeleton: const [
              Skeleton(height: 372, radius: Radii.card),
              Skeleton(height: 300, radius: Radii.card),
            ],
          )
        else
          ..._page(load),
      ],
    );
  }

  List<Widget> _page(MuscleLoad load) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    return [
      FittinCard(
        padding: const EdgeInsets.fromLTRB(Space.x3, Space.x4, Space.x3, Space.x1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x1),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Space.x3,
                runSpacing: Space.x2,
                children: [
                  Text(
                    w.hardSets(load.hardSets),
                    key: const Key('hard-sets'),
                    style: type.heading.copyWith(fontFeatures: tabular),
                  ),
                  const LoadLegend(),
                ],
              ),
            ),
            const SizedBox(height: Space.x3),
            BodyMap(
              shares: {for (final one in load.muscles) one.muscle: one.share},
              words: {for (final one in load.muscles) one.muscle: w.setsHalf(one.sets)},
              large: _large,
              onLarge: (side) => setState(() => _large = side),
              onMuscle: (muscle) => _open(load, muscle),
            ),
          ],
        ),
      ),
      if (load.muscles.isEmpty)
        HelpText(w.musclesEmptyBody)
      else ...[
        HelpText(w.tapMuscle),
        SectionLabel(w.byMuscle, trailing: _days == 7 ? null : w.perWeek),
        RowsCard(
          inset: Space.x4,
          children: [
            for (final one in load.muscles)
              _MuscleRow(
                key: Key('muscle-${one.muscle.runtimeType}'),
                one: one,
                weekly: _days != 7,
                onTap: () => _open(load, one.muscle),
              ),
          ],
        ),
      ],
      HelpText(w.musclesHelp),
      if (load.unknown > 0)
        Padding(
          padding: const EdgeInsets.only(top: Space.x2),
          child: Text(
            w.unknownSets(load.unknown),
            style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
          ),
        ),
    ];
  }
}

/// A muscle with a bar against the one that got the most.
class _MuscleRow extends StatelessWidget {
  const _MuscleRow({super.key, required this.one, required this.weekly, required this.onTap});

  final MuscleSets one;

  /// The sets a week beside those of all days.
  final bool weekly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x3, Space.x2),
          child: Row(
            children: [
              Expanded(
                flex: 11,
                child: Text(
                  w.muscle(one.muscle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(color: t.fg),
                ),
              ),
              const SizedBox(width: Space.x2),
              Expanded(
                flex: 12,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: one.share.clamp(0.02, 1),
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: loadColor(t, one.share),
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: (weekly ? 84 : 44) * scale,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: w.count(one.sets), style: type.numInline),
                      if (weekly)
                        TextSpan(
                          text: '  ${w.count(one.setsAWeek)}',
                          style: type.numInline.copyWith(color: t.fgMuted),
                        ),
                    ],
                  ),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: Space.x1),
              Icon(Icons.chevron_right_rounded, size: 20, color: t.fgFaint),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sheet of a muscle: how many sets, and which exercises they come from.
class _MuscleBody extends StatelessWidget {
  const _MuscleBody({required this.sets, required this.days, required this.onExercise});

  final MuscleSets? sets;
  final int days;
  final ValueChanged<MuscleExercise> onExercise;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final one = sets;
    if (one == null) {
      return Text(w.notTrained, style: type.body.copyWith(color: t.fgMuted));
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigNum(w.count(one.sets), unit: w.setsUnit),
          if (days != 7)
            Text(w.aWeek(w.setsHalf(one.setsAWeek)), style: type.label.copyWith(color: t.fgMuted)),
          const SizedBox(height: Space.x4),
          RowsCard(
            children: [
              for (final part in one.exercises)
                ListRow(
                  key: Key('part-${part.exercise.id}'),
                  title: part.exercise.name,
                  sub: part.main ? w.countsFull(part.hardSets) : w.countsHalf(part.hardSets),
                  trailing: Text(w.count(part.sets), style: type.numInline),
                  chevron: true,
                  onTap: () => onExercise(part),
                ),
            ],
          ),
          HelpText(w.musclesHelp),
        ],
      ),
    );
  }
}
