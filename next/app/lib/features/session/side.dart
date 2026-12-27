/// What stands next to the set on a wide screen: every exercise of the workout, and the notes.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/set_strings.dart';
import 'session_screen.dart';
import 'session_sheets.dart';

class SessionSide extends StatelessWidget {
  const SessionSide({super.key, required this.state, required this.view, required this.entry});

  final SessionState state;
  final WorkoutView view;

  /// The exercise that is shown.
  final EntryView? entry;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final entry = this.entry;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: Space.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(s.ss('exercises'), top: Space.x1),
          ExerciseList(state: state),
          SectionLabel(s.ss('notes')),
          RowGroup(
            children: [
              if (entry != null)
                _NoteRow(
                  key: const Key('note-exercise'),
                  label: entry.exercise.name,
                  text: entry.note,
                  onTap: () => state.note(entry: entry.id),
                ),
              _NoteRow(
                key: const Key('note-workout'),
                label: s.t('workoutNote'),
                text: view.note,
                onTap: state.note,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A note as it was typed, all of it; a tap changes it.
class _NoteRow extends StatelessWidget {
  const _NoteRow({super.key, required this.label, required this.text, required this.onTap});

  final String label, text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x3, Space.x3),
        child: Row(
          children: [
            Icon(Icons.sticky_note_2_outlined, size: 22, color: t.fgDim),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: type.label.copyWith(color: t.fgMuted)),
                  const SizedBox(height: 2),
                  Text(
                    text.isEmpty ? context.s.t('addNote') : text,
                    style: type.body.copyWith(color: text.isEmpty ? t.fgDim : t.fg),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.x2),
            Icon(
              text.isEmpty ? Icons.add_rounded : Icons.edit_outlined,
              size: 20,
              color: t.fgFaint,
            ),
          ],
        ),
      ),
    );
  }
}
