/// Choosing one exercise, for the workout or instead of another: the library's finder on a
/// page of its own. A name nobody knows makes an exercise of the lifter's own.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/exercise_finder.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';

/// [insteadOf]: the exercise that is replaced. Null when the page was left.
Future<ExerciseName?> pickExercise(
  BuildContext context, {
  required String title,
  String? info,
  String? insteadOf,
}) => Navigator.of(context).push<ExerciseName>(
  MaterialPageRoute(
    builder: (_) => _PickerPage(title: title, info: info, insteadOf: insteadOf),
  ),
);

class _PickerPage extends StatelessWidget {
  const _PickerPage({required this.title, required this.info, required this.insteadOf});

  final String title;
  final String? info;
  final String? insteadOf;

  @override
  Widget build(BuildContext context) {
    void choose(ExerciseName exercise) => Navigator.of(context).pop(exercise);
    return PageScaffold.body(
      layout: PageLayout.detail,
      body: ExerciseFinder(
        header: ScreenHeader(
          back: true,
          eyebrow: context.s.ss('menuWorkout'),
          title: title,
          subtitle: info,
        ),
        insteadOf: insteadOf,
        onTap: (card) => choose(ExerciseName(id: card.id, name: card.name)),
        onNew: (name) => choose(ExerciseName(id: ownExerciseId(name), name: name)),
      ),
    );
  }
}
