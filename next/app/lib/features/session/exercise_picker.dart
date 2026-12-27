/// Choosing an exercise: searched by name, by what it is done with and by muscle. Before
/// that, for a swap the exercises like the one replaced, then those done lately, then all.
/// A name nobody knows makes an exercise of the lifter's own.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/exercise_words.dart';
import '../../widgets/set_strings.dart';
import '../../widgets/set_words.dart';

/// [insteadOf]: the exercise that is replaced. Null when the sheet is closed.
Future<ExerciseName?> pickExercise(
  BuildContext context, {
  required String title,
  String? info,
  String? insteadOf,
}) => showFittinSheet<ExerciseName>(
  context,
  title: title,
  tall: true,
  builder: (_) => _ExercisePicker(info: info, insteadOf: insteadOf),
);

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.info, required this.insteadOf});

  final String? info;
  final String? insteadOf;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  final _search = TextEditingController();
  EquipmentKind? _equipment;
  Muscle? _muscle;

  /// Which of the two filters is open: `equipment` or `muscle`.
  String? _open;

  /// What is listed, and the search it answers. Null while the first list is read.
  List<Choices>? _found;
  String _answered = '';

  Timer? _wait;
  int _asked = 0;

  String get _typed => _search.text.trim();

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _changed(String _) {
    // What was asked before is about other words: it must not come over these.
    _asked++;
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 120), _find);
    setState(() {});
  }

  void _filter({EquipmentKind? equipment, Muscle? muscle}) {
    setState(() {
      _equipment = equipment;
      _muscle = muscle;
      _open = null;
    });
    _find();
  }

  Future<void> _find() async {
    final app = context.appRead;
    final asked = ++_asked;
    final text = _typed;
    final all = text.isEmpty && _equipment == null && _muscle == null;
    final found = await app.attempt(() async {
      if (all) return app.core.choices(insteadOf: widget.insteadOf);
      final cards = await app.core.exercises(text, equipment: _equipment, muscle: _muscle);
      cards.removeWhere((card) => card.id == widget.insteadOf);
      return [Choices(group: const ChoiceGroupOthers(), exercises: cards)];
    }, retry: again(_find));
    if (found == null || !mounted || asked != _asked) return;
    setState(() {
      _found = found;
      _answered = text;
    });
  }

  void _choose(ExerciseName exercise) => Navigator.of(context).pop(exercise);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final found = _found;
    final typed = _typed;
    final cards = [for (final group in found ?? const <Choices>[]) ...group.exercises];
    // Offered once the answer to these very words is there and none is called so.
    final own =
        typed.isNotEmpty &&
        _answered == typed &&
        cards.every((card) => card.name.toLowerCase() != typed.toLowerCase());
    final rows = <Widget>[
      if (found != null)
        for (final Choices(:group, :exercises) in found) ...[
          if (found.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: Space.x4, bottom: Space.x1),
              child: Eyebrow(
                s.ss(switch (group) {
                  ChoiceGroupSimilar() => 'pickSimilar',
                  ChoiceGroupRecent() => 'pickRecent',
                  _ => 'pickOthers',
                }),
              ),
            ),
          for (final card in exercises)
            _Row(
              key: Key('pick-${card.id}'),
              label: card.name,
              sub: exerciseAbout(s, card),
              value: card.own
                  ? s.ss('pickOwn')
                  : group is ChoiceGroupRecent && card.lastAt != null
                  ? shortDateText(s, at(card.lastAt!))
                  : null,
              onTap: () => _choose(ExerciseName(id: card.id, name: card.name)),
            ),
        ],
      if (own)
        _Row(
          key: const Key('pick-new'),
          icon: Icons.add_rounded,
          label: s.t('newExercise', {'name': typed}),
          sub: s.ss('pickNewSub'),
          onTap: () => _choose(ExerciseName(id: ownExerciseId(typed), name: typed)),
        ),
      if (found != null && cards.isEmpty && !own)
        Padding(
          padding: const EdgeInsets.all(Space.x6),
          child: Text(
            s.t('noMatch'),
            textAlign: TextAlign.center,
            style: type.body.copyWith(color: t.fgMuted),
          ),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.info != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: Text(widget.info!, style: type.label.copyWith(color: t.fgDim)),
          ),
        TextField(
          key: const Key('exercise-search'),
          controller: _search,
          style: type.body,
          onChanged: _changed,
          decoration: InputDecoration(
            hintText: s.t('searchEx'),
            prefixIcon: Icon(Icons.search_rounded, color: t.fgMuted),
          ),
        ),
        const SizedBox(height: Space.x1),
        Row(
          children: [
            Flexible(
              child: _FilterChip(
                key: const Key('filter-equipment'),
                label: _equipment == null ? s.ss('filterEquipment') : equipmentText(s, _equipment!),
                chosen: _equipment != null,
                open: _open == 'equipment',
                onTap: () => _equipment != null
                    ? _filter(muscle: _muscle)
                    : setState(() => _open = _open == 'equipment' ? null : 'equipment'),
              ),
            ),
            const SizedBox(width: Space.x2),
            Flexible(
              child: _FilterChip(
                key: const Key('filter-muscle'),
                label: _muscle == null ? s.ss('filterMuscle') : muscleText(s, _muscle!),
                chosen: _muscle != null,
                open: _open == 'muscle',
                onTap: () => _muscle != null
                    ? _filter(equipment: _equipment)
                    : setState(() => _open = _open == 'muscle' ? null : 'muscle'),
              ),
            ),
          ],
        ),
        Expanded(
          child: _open != null
              ? SingleChildScrollView(
                  padding: const EdgeInsets.only(top: Space.x1),
                  child: Wrap(
                    spacing: Space.x2,
                    children: [
                      if (_open == 'equipment')
                        for (final kind in equipmentKinds)
                          FittinChip(
                            label: equipmentText(s, kind),
                            onTap: () => _filter(equipment: kind, muscle: _muscle),
                          )
                      else
                        for (final muscle in muscles)
                          FittinChip(
                            label: muscleText(s, muscle),
                            onTap: () => _filter(equipment: _equipment, muscle: muscle),
                          ),
                    ],
                  ),
                )
              : found == null
              ? ListView(
                  children: [
                    for (var i = 0; i < 7; i++)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: Space.x5),
                        child: Skeleton(height: 14),
                      ),
                  ],
                )
              : ListView.builder(
                  // A new search starts at its best answer.
                  key: ValueKey((_answered, _equipment, _muscle)),
                  padding: EdgeInsets.zero,
                  itemCount: rows.length,
                  itemBuilder: (_, i) => rows[i],
                ),
        ),
      ],
    );
  }
}

/// A filter: a tap opens its choices; when one is chosen the chip has it, and a tap takes
/// it off.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.chosen,
    required this.open,
    required this.onTap,
  });

  final String label;
  final bool chosen;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FittinChip(
    label: label,
    selected: chosen || open,
    icon: chosen
        ? Icons.close_rounded
        : open
        ? Icons.expand_less_rounded
        : Icons.expand_more_rounded,
    onTap: onTap,
  );
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.label,
    required this.sub,
    this.value,
    this.icon,
    required this.onTap,
  });

  final String label;
  final String sub;
  final String? value;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      pressedScale: 1,
      semanticLabel: [label, if (sub.isNotEmpty) sub, ?value].join(', '),
      excludeChildSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.gym),
        padding: const EdgeInsets.symmetric(vertical: Space.x2),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: t.divider, width: hairline(context)),
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: t.accent),
              const SizedBox(width: Space.x3),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: type.body.copyWith(fontWeight: FontWeight.w500),
                  ),
                  if (sub.isNotEmpty)
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                    ),
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: Space.x3),
              Text(value!, style: type.label.copyWith(color: t.fgMuted)),
            ],
          ],
        ),
      ),
    );
  }
}
