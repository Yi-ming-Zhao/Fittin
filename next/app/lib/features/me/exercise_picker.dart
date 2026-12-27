/// Choosing several exercises from the library: the lifts of a bar, the milestone lifts.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/exercise_finder.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

/// The chosen exercises in the order they were chosen; null when the page was left.
Future<List<ExerciseName>?> pickExercises(
  BuildContext context, {
  required String title,
  List<ExerciseName> chosen = const [],
  EquipmentKind? equipment,
}) => openPage<List<ExerciseName>>(
  context,
  _PickPage(title: title, chosen: chosen, equipment: equipment),
);

class _PickPage extends StatefulWidget {
  const _PickPage({required this.title, required this.chosen, required this.equipment});

  final String title;
  final List<ExerciseName> chosen;
  final EquipmentKind? equipment;

  @override
  State<_PickPage> createState() => _PickPageState();
}

class _PickPageState extends State<_PickPage> {
  late final _chosen = [...widget.chosen];

  void _turn(ExerciseCard card) => setState(() {
    final had = _chosen.length;
    _chosen.removeWhere((one) => one.id == card.id);
    if (_chosen.length == had) _chosen.add(ExerciseName(id: card.id, name: card.name));
  });

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return PageScaffold.body(
      layout: PageLayout.detail,
      bottomBar: Padding(
        padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3),
        child: PrimaryButton(
          key: const Key('pick-done'),
          label: _chosen.isEmpty ? s.ms('chooseNone') : s.mn('chooseDone', _chosen.length),
          onPressed: () => Navigator.of(context).pop(_chosen),
        ),
      ),
      body: ExerciseFinder(
        header: ScreenHeader(back: true, eyebrow: s.ms('exercises'), title: widget.title),
        chosen: _chosen,
        equipment: widget.equipment,
        onTap: _turn,
      ),
    );
  }
}
