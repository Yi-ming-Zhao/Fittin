/// Exercises of the library to choose from: the ones done lately first, a search by any of
/// their names, and what they are done with. One, or several in the order they are tapped.
library;

import 'package:material_ui/material_ui.dart';

import '../app/state.dart';
import '../app/strings.dart';
import '../bridge/core.dart';
import '../design/design.dart';
import 'exercise_strings.dart';
import 'set_words.dart' show ownExerciseId;

/// The chosen exercise; null when the sheet was closed.
Future<ExerciseName?> pickOneExercise(BuildContext context, {required String title}) async =>
    (await _pick(context, title: title, many: false))?.single;

/// The chosen exercises in the order they were tapped; empty when the sheet was closed.
Future<List<ExerciseName>> pickExercises(BuildContext context, {required String title}) async =>
    await _pick(context, title: title, many: true) ?? const [];

Future<List<ExerciseName>?> _pick(
  BuildContext context, {
  required String title,
  required bool many,
}) => showFittinSheet<List<ExerciseName>>(
  context,
  title: title,
  tall: true,
  builder: (_) => _Picker(many: many),
);

String equipmentText(Strings s, EquipmentKind kind) => s.xs(switch (kind) {
  EquipmentKindBarbell() => 'eqBarbell',
  EquipmentKindDumbbell() => 'eqDumbbell',
  EquipmentKindKettlebell() => 'eqKettlebell',
  EquipmentKindCable() => 'eqCable',
  EquipmentKindMachine() => 'eqMachine',
  EquipmentKindBodyweight() => 'eqBodyweight',
  EquipmentKindBand() => 'eqBand',
  _ => 'eqMixed',
});

const equipmentKinds = <EquipmentKind>[
  EquipmentKindBarbell(),
  EquipmentKindDumbbell(),
  EquipmentKindMachine(),
  EquipmentKindCable(),
  EquipmentKindBodyweight(),
  EquipmentKindKettlebell(),
  EquipmentKindBand(),
  EquipmentKindMixed(),
];

class _Picker extends StatefulWidget {
  const _Picker({required this.many});

  final bool many;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  final _search = TextEditingController();
  EquipmentKind? _equipment;
  List<ExerciseCard>? _found;
  final _chosen = <ExerciseName>[];
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final app = context.appRead;
    final asked = ++_asked;
    final found = await app.attempt(
      () => app.core.exercises(_search.text.trim(), equipment: _equipment),
    );
    if (found != null && mounted && asked == _asked) setState(() => _found = found);
  }

  void _tap(ExerciseName exercise) {
    if (!widget.many) return Navigator.of(context).pop([exercise]);
    setState(() {
      final at = _chosen.indexWhere((one) => one.id == exercise.id);
      if (at < 0) {
        _chosen.add(exercise);
      } else {
        _chosen.removeAt(at);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final typed = _search.text.trim();
    final found = _found;
    // What was done lately is on top only while nothing is searched.
    final lately = typed.isEmpty
        ? [...?found?.where((card) => card.lastAt != null).take(8)]
        : const <ExerciseCard>[];
    final rest = [...?found?.where((card) => !lately.contains(card))];
    final exact = [...?found].any(
      (card) => [card.name, card.fullName].any((name) => name.toLowerCase() == typed.toLowerCase()),
    );
    final made = _chosen.where((one) => one.id.startsWith('own:') && one.name == typed);
    final rows = <Widget>[
      if (typed.isNotEmpty && found != null && !exact)
        _NewRow(
          name: typed,
          number: made.isEmpty ? null : _chosen.indexOf(made.first) + 1,
          onTap: () => _tap(ExerciseName(id: ownExerciseId(typed), name: typed)),
        ),
      if (found == null)
        for (var i = 0; i < 7; i++)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.x5),
            child: Skeleton(height: 14),
          )
      else if (found.isEmpty && typed.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.x8),
          child: Text(
            s.xs('noneHere'),
            textAlign: TextAlign.center,
            style: type.body.copyWith(color: t.fgMuted),
          ),
        ),
      if (lately.isNotEmpty) SectionLabel(s.xs('lately'), top: Space.x3),
      for (final card in lately) _row(card),
      if (lately.isNotEmpty && rest.isNotEmpty) SectionLabel(s.xs('more'), top: Space.x5),
      for (final card in rest) _row(card),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('exercise-search'),
          controller: _search,
          style: type.body,
          textInputAction: TextInputAction.search,
          onChanged: (_) {
            setState(() {});
            _find();
          },
          decoration: InputDecoration(
            hintText: s.xs('searchHint'),
            prefixIcon: Icon(Icons.search_rounded, color: t.fgMuted),
          ),
        ),
        const SizedBox(height: Space.x2),
        SizedBox(
          height: Targets.min,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final kind in [null, ...equipmentKinds])
                Padding(
                  padding: const EdgeInsets.only(right: Space.x2),
                  child: FittinChip(
                    label: kind == null ? s.xs('all') : equipmentText(s, kind),
                    selected: _equipment == kind,
                    onTap: () {
                      setState(() => _equipment = kind);
                      _find();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: const Key('exercise-list'),
            padding: const EdgeInsets.only(bottom: Space.x4),
            itemCount: rows.length,
            itemBuilder: (_, i) => rows[i],
          ),
        ),
        if (widget.many)
          Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: PrimaryButton(
              key: const Key('exercise-add'),
              label: _chosen.isEmpty ? s.xs('add0') : s.xn('add', _chosen.length),
              onPressed: _chosen.isEmpty ? null : () => Navigator.of(context).pop(_chosen),
            ),
          ),
      ],
    );
  }

  Widget _row(ExerciseCard card) {
    final s = context.s;
    final at = _chosen.indexWhere((one) => one.id == card.id);
    return _ExerciseRow(
      key: Key('exercise-${card.id}'),
      name: card.name,
      sub: [
        if (card.own) s.xs('own'),
        if (card.equipment case final kind?) equipmentText(s, kind),
      ].join(' · '),
      number: at < 0 ? null : at + 1,
      onTap: () => _tap(ExerciseName(id: card.id, name: card.name)),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    super.key,
    required this.name,
    required this.sub,
    required this.number,
    required this.onTap,
    this.icon,
  });

  final String name;
  final String sub;

  /// Its place among the chosen ones, from 1.
  final int? number;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      pressedScale: 1,
      selected: number != null,
      semanticLabel: name,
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
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: type.body.copyWith(fontWeight: FontWeight.w500)),
                  if (sub.isNotEmpty)
                    Text(
                      sub,
                      style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                    ),
                ],
              ),
            ),
            if (number case final number?) ...[
              const SizedBox(width: Space.x3),
              DecoratedBox(
                decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                child: SizedBox.square(
                  dimension: 26,
                  child: Center(
                    child: MediaQuery.withNoTextScaling(
                      child: Text('$number', style: type.numberAt(14, color: t.accentInk)),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NewRow extends StatelessWidget {
  const _NewRow({required this.name, required this.number, required this.onTap});

  final String name;
  final int? number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _ExerciseRow(
    key: const Key('exercise-new'),
    name: context.s.xs('makeNew', {'name': name}),
    sub: '',
    number: number,
    onTap: onTap,
    icon: Icons.add_rounded,
  );
}
