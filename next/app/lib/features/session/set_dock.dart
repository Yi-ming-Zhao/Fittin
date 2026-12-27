/// The bottom of the session: undo, the one thing to do now, and ⋯ with everything else.
/// The same under the cards and the classic list.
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
import 'set_sheet.dart';

typedef _Now = (String key, String label, IconData icon, VoidCallback run);

class SetDock extends StatelessWidget {
  const SetDock({super.key, required this.state, required this.view, required this.current});

  final SessionState state;
  final WorkoutView view;
  final Found? current;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final (key, label, icon, run) = _now(s);
    // Large text would only make the buttons shrink their words again.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SessionDock(
        primaryKey: Key(key),
        label: label,
        icon: icon,
        onPressed: run,
        undoLabel: s.t('undo'),
        onUndo: view.undo == null ? null : state.undo,
        moreLabel: s.t('menu'),
        onMore: () => showSetSheet(context, state),
      ),
    );
  }

  _Now _now(Strings s) {
    final finish = ('dock-finish', s.ss('finishIt'), Icons.done_all_rounded, state.finish);
    final now = current;
    if (now == null) {
      final entry = state.shownEntry;
      if (entry == null) {
        return ('add-exercise', s.t('addExercise'), Icons.add_rounded, state.addExercise);
      }
      if (entry.skipped && openCount(view) > 0) {
        return (
          'bring-back',
          s.t('unskipEx'),
          Icons.undo_rounded,
          () => state.skipExercise(entry.id),
        );
      }
      if (entry.sets.isEmpty) {
        return ('add-set', s.t('addSet'), Icons.add_rounded, () => state.addSet(entry.id));
      }
      return finish;
    }
    if (now.set.done != null) {
      if (openCount(view) == 0) return finish;
      return ('next-set', s.ss('nextSetShort'), Icons.arrow_forward_rounded, state.log);
    }
    if (state.missesWeight(now)) {
      return ('enter-weight', s.ss('enterWeight'), Icons.edit_rounded, state.log);
    }
    if (state.repsOf(now.set) == null) {
      final what = isTimed(now.set) ? 'enterSecs' : 'enterReps';
      return ('done', s.ss(what), Icons.edit_rounded, state.log);
    }
    return ('done', s.ss('logSetShort'), Icons.check_rounded, state.log);
  }
}
