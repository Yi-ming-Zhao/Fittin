/// The exercise library (1.6 `exercise_library_management_screen.dart`): find an exercise,
/// open it, add one of your own.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/exercise_finder.dart';
import 'exercise_editor_screen.dart';
import 'exercise_screen.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  /// Grows when an exercise may have changed, so that the list is read again.
  int _version = 0;

  Future<void> _open(ExerciseCard card) async {
    await openPage<void>(context, ExerciseScreen(id: card.id));
    if (mounted) setState(() => _version++);
  }

  Future<void> _new([String name = '']) async {
    final made = await openPage<String>(context, ExerciseEditorScreen(name: name));
    if (!mounted) return;
    setState(() => _version++);
    if (made != null) await openPage<void>(context, ExerciseScreen(id: made));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return PageScaffold.body(
      layout: PageLayout.detail,
      body: ExerciseFinder(
        version: _version,
        onTap: _open,
        onNew: _new,
        header: ScreenHeader(
          back: true,
          eyebrow: s.ms('training'),
          title: s.ms('exercises'),
          trailing: [
            GlassIconButton(
              key: const Key('exercise-new'),
              icon: Icons.add_rounded,
              tooltip: s.ms('newExercise'),
              onPressed: _new,
            ),
          ],
        ),
      ),
    );
  }
}
