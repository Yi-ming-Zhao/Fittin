/// Which exercise and which set: the eyebrow, the exercise's name (tap it for all the
/// exercises) and the rail of its sets.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'session_logic.dart';
import 'session_screen.dart';
import 'session_sheets.dart';
import 'session_strings.dart';

class ExerciseHeader extends StatelessWidget {
  const ExerciseHeader({
    super.key,
    required this.state,
    required this.view,
    required this.entry,
    required this.current,
  });

  final SessionState state;
  final WorkoutView view;
  final EntryView entry;
  final Found? current;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final at = view.entries.indexWhere((other) => other.id == entry.id) + 1;
    final set = current?.entry.id == entry.id ? current!.set : null;
    final setAt = set == null ? 0 : entry.sets.indexWhere((other) => other.id == set.id) + 1;
    final group = groupLabel(view, entry);
    final setPart = set == null ? null : s.ss('setOf', {'i': setAt, 'n': entry.sets.length});
    final eyebrow = [
      ?group,
      s.ss('exerciseOf', {'i': at, 'n': view.entries.length}),
      ?setPart,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Pressable(
          key: const Key('exercise-title'),
          onTap: () => showExercises(context, state),
          overlay: false,
          pressedScale: 0.99,
          tooltip: s.ss('exercises'),
          semanticLabel: '$eyebrow, ${entry.exercise.name}',
          excludeChildSemantics: true,
          child: Padding(
            padding: const EdgeInsets.only(top: Space.x1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(eyebrow),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.title,
                      ),
                    ),
                    Icon(Icons.arrow_drop_down_rounded, size: 28, color: t.fgMuted),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (entry.sets.isNotEmpty)
          SizedBox(
            height: 36,
            // The rail keeps its 48 px touch area; the lines around it lend it the room.
            child: OverflowBox(
              minHeight: Targets.min,
              maxHeight: Targets.min,
              child: SetRail(
                semanticsLabel: setPart,
                onSelect: entry.skipped ? null : (i) => state.pick(entry.sets[i].id),
                sets: [for (final one in entry.sets) _rail(s.ss('bw'), one, one.id == set?.id)],
              ),
            ),
          ),
        if (entry.hint.isNotEmpty) _Line(entry.hint),
        if (entry.swappedFrom != null) _Line(s.t('swappedFrom', {'name': entry.swappedFrom!.name})),
        if (entry.note.isNotEmpty) _Line(entry.note, icon: Icons.sticky_note_2_outlined),
      ],
    );
  }

  RailSet _rail(String bodyweight, SetView set, bool now) {
    final done = set.done;
    return RailSet(
      now
          ? RailState.current
          : done != null
          ? (missed(set) ? RailState.failed : RailState.done)
          : isSkipped(set) || entry.skipped
          ? RailState.skipped
          : RailState.upcoming,
      warmup: set.role is RoleWarmup,
      label: done == null
          ? shortAim(set, bodyweight: bodyweight)
          : shortDone(done, timed: isTimed(set)),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, {this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x1),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: t.fgMuted),
            const SizedBox(width: Space.x1),
          ],
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.label.copyWith(color: t.fgMuted),
            ),
          ),
        ],
      ),
    );
  }
}
