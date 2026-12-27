/// Exercises for a day of a plan, or for training without one: the library's list, with the
/// ones done lately first. One, or several in the order they are tapped.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/exercise_finder.dart';
import '../me/exercise_editor_screen.dart';
import 'plans_strings.dart';

/// The chosen exercise; null when the page was left.
Future<ExerciseCard?> pickOneExercise(
  BuildContext context, {
  required String title,
  required String eyebrow,
}) async => (await _pick(
  context,
  PickExercisesScreen(title: title, eyebrow: eyebrow, many: false),
))?.single;

/// The chosen exercises in the order they were tapped; empty when the page was left.
Future<List<ExerciseCard>> pickExercises(
  BuildContext context, {
  required String title,
  required String eyebrow,
}) async =>
    await _pick(context, PickExercisesScreen(title: title, eyebrow: eyebrow, many: true)) ??
    const [];

Future<List<ExerciseCard>?> _pick(BuildContext context, PickExercisesScreen screen) =>
    Navigator.of(context).push(MaterialPageRoute<List<ExerciseCard>>(builder: (_) => screen));

class PickExercisesScreen extends StatefulWidget {
  const PickExercisesScreen({
    super.key,
    required this.title,
    required this.eyebrow,
    required this.many,
  });

  final String title;
  final String eyebrow;
  final bool many;

  @override
  State<PickExercisesScreen> createState() => _PickExercisesScreenState();
}

class _PickExercisesScreenState extends State<PickExercisesScreen> {
  final _chosen = <ExerciseCard>[];
  int _version = 0;

  void _tap(ExerciseCard card) {
    if (!widget.many) return Navigator.of(context).pop([card]);
    setState(() {
      final had = _chosen.length;
      _chosen.removeWhere((one) => one.id == card.id);
      if (_chosen.length == had) _chosen.add(card);
    });
  }

  /// An exercise the library does not have is made first, and is then chosen.
  Future<void> _new(String name) async {
    final app = context.appRead;
    final id = await Navigator.of(context)
        .push(MaterialPageRoute<String>(builder: (_) => ExerciseEditorScreen(name: name)));
    if (id == null || !mounted) return;
    final made = await app.attempt(() => app.core.exercise(id));
    if (made == null || !mounted) return;
    setState(() => _version++);
    _tap(made.card);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return PageScaffold.body(
      layout: PageLayout.detail,
      bottomBar: widget.many
          ? Padding(
              padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3),
              child: PrimaryButton(
                key: const Key('pick-done'),
                label: _chosen.isEmpty ? s.ps('pickNone') : s.pn('pickDone', _chosen.length),
                onPressed: _chosen.isEmpty ? null : () => Navigator.of(context).pop(_chosen),
              ),
            )
          : null,
      body: ExerciseFinder(
        header: ScreenHeader(back: true, eyebrow: widget.eyebrow, title: widget.title),
        chosen: widget.many
            ? [for (final card in _chosen) ExerciseName(id: card.id, name: card.name)]
            : null,
        version: _version,
        onTap: _tap,
        onNew: _new,
      ),
    );
  }
}
