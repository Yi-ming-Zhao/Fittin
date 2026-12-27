/// Which exercise and which set: the eyebrow, the exercise's name (tap it for all the
/// exercises) and the rail of its sets.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';
import 'session_screen.dart';
import 'session_sheets.dart';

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
    final group = groupLabel(view, entry);
    final eyebrow = [
      ?group,
      s.ss('exerciseOf', {'i': at, 'n': view.entries.length}),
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
          SetRail(
            semanticsLabel: set == null ? null : setLabel(s, entry, set),
            onSelect: entry.skipped ? null : (i) => state.pick(entry.sets[i].id),
            sets: [for (final one in entry.sets) _rail(s, one, one.id == set?.id)],
          ),
        if (entry.setup.isNotEmpty) _Line(entry.setup, icon: Icons.tune_rounded),
        if (entry.hint.isNotEmpty) _Line(entry.hint),
        if (entry.setsNext case final share?)
          _Line(
            s.ss(share < 1 ? 'testNext' : 'startNext', {'pct': percent(share)}),
            icon: Icons.flag_outlined,
            lines: 3,
          ),
        if (entry.swappedFrom != null) _Line(s.t('swappedFrom', {'name': entry.swappedFrom!.name})),
        if (entry.note.isNotEmpty) _Line(entry.note, icon: Icons.sticky_note_2_outlined),
      ],
    );
  }

  RailSet _rail(Strings s, SetView set, bool now) {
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
      label: done == null ? shortAim(s, entry, set) : shortDone(done, timed: isTimed(set)),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, {this.icon, this.lines = 1});

  final String text;
  final IconData? icon;
  final int lines;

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
              maxLines: lines,
              overflow: TextOverflow.ellipsis,
              style: context.type.label.copyWith(color: t.fgMuted),
            ),
          ),
        ],
      ),
    );
  }
}
