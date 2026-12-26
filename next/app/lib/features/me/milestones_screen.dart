/// The milestone lifts (1.6 `milestone_exercise_settings_screen.dart`): whose estimated max
/// the first screen shows, and whose records are marked. Only the chosen ones stand here,
/// in their order; the whole library opens to choose.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/exercise_words.dart';
import 'exercise_picker.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

class MilestonesScreen extends StatefulWidget {
  const MilestonesScreen({super.key});

  @override
  State<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends State<MilestonesScreen> {
  Milestones? _milestones;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final read = await readFor(app, app.core.milestones);
    if (read == null || !mounted) return;
    setState(() {
      _failure = read.$2;
      _milestones = read.$1 ?? _milestones;
    });
  }

  Future<void> _set(List<String> ids) async {
    final app = context.appRead;
    final set = await app.attempt(() => app.core.setMilestones(ids));
    if (set == null || !mounted) return;
    setState(() => _milestones = set);
    // Today shows their trends.
    await app.refreshHome();
  }

  Future<void> _choose() async {
    final now = _milestones!;
    final picked = await pickExercises(
      context,
      title: context.appRead.s.ms('milestones'),
      chosen: [for (final lift in now.exercises) ExerciseName(id: lift.id, name: lift.name)],
    );
    if (picked != null && mounted) await _set([for (final lift in picked) lift.id]);
  }

  void _move(int from, int to) {
    final ids = [for (final lift in _milestones!.exercises) lift.id];
    ids.insert(to, ids.removeAt(from));
    // Under the finger at once; the core's answer follows.
    final lifts = {for (final lift in _milestones!.exercises) lift.id: lift};
    setState(
      () => _milestones = Milestones(chosen: true, exercises: [for (final id in ids) lifts[id]!]),
    );
    _set(ids);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final milestones = _milestones;
    final failure = _failure;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ms('training'),
          title: s.ms('milestones'),
          subtitle: s.ms('milestonesSub'),
        ),
        if (failure != null)
          PageFailure(title: s.ms('errMilestones'), failure: failure, onRetry: _load)
        else if (milestones == null)
          const SkeletonCard(lines: [0.6, 0.6, 0.6], height: 200)
        else ...[
          FittinCard(
            padding: EdgeInsets.zero,
            child: ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, _, _) => Material(
                type: MaterialType.transparency,
                child: GlassSurface(frosted: false, child: child),
              ),
              onReorderItem: _move,
              children: [
                for (final (i, lift) in milestones.exercises.indexed)
                  _LiftRow(
                    key: ValueKey(lift.id),
                    index: i,
                    lift: lift,
                    single: milestones.exercises.length == 1,
                    onRemove: () => _set([
                      for (final one in milestones.exercises)
                        if (one.id != lift.id) one.id,
                    ]),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.x4),
          SecondaryButton(
            key: const Key('milestones-choose'),
            icon: Icons.add_rounded,
            label: s.ms('chooseLifts'),
            onPressed: _choose,
          ),
          const SizedBox(height: Space.x2),
          if (milestones.chosen)
            Center(
              child: TextAction(
                key: const Key('milestones-reset'),
                label: s.ms('milestonesReset'),
                onPressed: () => _set(const []),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: Text(
                s.ms('milestonesAuto'),
                textAlign: TextAlign.center,
                style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
              ),
            ),
        ],
      ],
    );
  }
}

class _LiftRow extends StatelessWidget {
  const _LiftRow({
    super.key,
    required this.index,
    required this.lift,
    required this.single,
    required this.onRemove,
  });

  final int index;
  final ExerciseCard lift;
  final bool single;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    return Column(
      children: [
        if (index > 0) const RowLine(inset: 68),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            children: [
              const SizedBox(width: 14),
              EquipmentDisc(lift.equipment),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.x2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lift.name, style: type.heading.copyWith(fontSize: 16)),
                      Text(
                        s.musclesOf(lift.muscles),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                ),
              ),
              if (!single) ...[
                SizedBox.square(
                  dimension: Targets.min,
                  child: IconButton(
                    key: Key('milestone-remove-${lift.id}'),
                    tooltip: s.ms('removeLift', {'name': lift.name}),
                    icon: Icon(Icons.close_rounded, size: 20, color: t.fgMuted),
                    onPressed: onRemove,
                  ),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: SizedBox.square(
                    dimension: Targets.min,
                    child: Icon(Icons.drag_handle_rounded, size: 22, color: t.fgMuted),
                  ),
                ),
              ] else
                const SizedBox(width: 14),
            ],
          ),
        ),
      ],
    );
  }
}
