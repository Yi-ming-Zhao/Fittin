/// An exercise of the lifter's own (1.6 custom exercise editor): its names, what it is
/// loaded with, what it trains, and how it is done. The muscles are one list instead of the
/// two of 1.6: a tap chooses, a second one makes it a lesser one, a third takes it off.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/common.dart' show PadKind, showPad;
import '../../widgets/exercise_finder.dart' show EquipmentGrid;
import '../../widgets/exercise_words.dart';
import 'me_strings.dart';

/// The most details of how an exercise is done.
const _maxTechniques = 6;

class ExerciseEditorScreen extends StatefulWidget {
  const ExerciseEditorScreen({super.key, this.id, this.form, this.copiedFrom, this.name = ''});

  /// The exercise that is changed; null for a new one.
  final String? id;

  /// What it starts with; null for an empty form.
  final ExerciseForm? form;
  final String? copiedFrom;

  /// The name of a new one, when the lifter searched for it.
  final String name;

  @override
  State<ExerciseEditorScreen> createState() => _ExerciseEditorScreenState();
}

class _ExerciseEditorScreenState extends State<ExerciseEditorScreen> {
  late final _nameEn = TextEditingController(text: widget.form?.nameEn ?? _typed(chinese: false));
  late final _nameZh = TextEditingController(text: widget.form?.nameZh ?? _typed(chinese: true));
  late final _tags = TextEditingController(text: widget.form?.tags.join(', ') ?? '');
  late ExerciseForm _form = widget.form ?? _empty(context.appRead.unit);
  late bool _more = widget.form != null && _hasMore(widget.form!);
  List<ExerciseProblem> _problems = const [];
  bool _busy = false;

  /// The searched name goes to the field of its script.
  String _typed({required bool chinese}) =>
      RegExp(r'[\u4e00-\u9fff]').hasMatch(widget.name) == chinese ? widget.name : '';

  static ExerciseForm _empty(WeightUnit unit) => ExerciseForm(
    nameEn: '',
    nameZh: '',
    movement: const MovementHorizontalPress(),
    equipment: const EquipmentKindBarbell(),
    load: const LoadMeaningTotalExternal(),
    step: Weight(value: isKg(unit) ? 2.5 : 5, unit: unit),
    primary: const [],
    secondary: const [],
    laterality: const LateralityBilateral(),
    grip: const GripStandard(),
    position: const PositionStanding(),
    measurement: const MeasurementRepetitions(),
    techniques: const [],
    tags: const [],
  );

  static bool _hasMore(ExerciseForm form) =>
      form.techniques.isNotEmpty ||
      form.tags.isNotEmpty ||
      form.variation != null ||
      form.grip is! GripStandard ||
      form.measurement is! MeasurementRepetitions;

  @override
  void dispose() {
    _nameEn.dispose();
    _nameZh.dispose();
    _tags.dispose();
    super.dispose();
  }

  void _set(ExerciseForm form) => setState(() {
    _form = form;
    _problems = const [];
  });

  /// What the number on a set usually means with this equipment.
  static LoadMeaning _usualLoad(EquipmentKind kind) => switch (kind) {
    EquipmentKindDumbbell() || EquipmentKindKettlebell() => const LoadMeaningPerDumbbell(),
    EquipmentKindCable() => const LoadMeaningCableStack(),
    EquipmentKindMachine() => const LoadMeaningMachineStack(),
    EquipmentKindBodyweight() => const LoadMeaningBodyweight(),
    EquipmentKindBand() => const LoadMeaningBandResistance(),
    _ => const LoadMeaningTotalExternal(),
  };

  Future<void> _chooseEquipment() async {
    final picked = await showFittinSheet<EquipmentKind>(
      context,
      title: context.appRead.s.ms('fEquipment'),
      builder: (context) => SingleChildScrollView(
        child: EquipmentGrid(
          chosen: _form.equipment,
          onChanged: (kind) => Navigator.of(context).pop(kind),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _set(_form.copyWith(equipment: picked, load: _usualLoad(picked)));
  }

  /// A choice from a list of words.
  Future<T?> _choose<T>(String title, List<T> all, T? chosen, String Function(T one) word) =>
      showFittinSheet<T>(
        context,
        title: title,
        builder: (context) => SingleChildScrollView(
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: Space.x2,
              children: [
                for (final one in all)
                  FittinChip(
                    key: Key('choose-${one.runtimeType}'),
                    label: word(one),
                    selected: one == chosen,
                    onTap: () => Navigator.of(context).pop(one),
                  ),
              ],
            ),
          ),
        ),
      );

  Future<void> _typeStep() async {
    final typed = await showPad(
      context,
      kind: PadKind.weight,
      title: context.appRead.s.ms('fStep'),
      unit: unitText(_form.step.unit),
      value: _form.step.value,
      chips: [
        for (final value in isKg(_form.step.unit) ? const [1.0, 2.5, 5.0] : const [2.5, 5.0, 10.0])
          (value, number(value)),
      ],
    );
    final value = typed?.value;
    if (value == null || !mounted) return;
    _set(
      _form.copyWith(
        step: Weight(value: value, unit: _form.step.unit),
      ),
    );
  }

  void _turn(Muscle muscle) {
    List<Muscle> without(List<Muscle> list) => [
      for (final one in list)
        if (one != muscle) one,
    ];
    if (_form.primary.contains(muscle)) {
      _set(
        _form.copyWith(primary: without(_form.primary), secondary: [..._form.secondary, muscle]),
      );
    } else if (_form.secondary.contains(muscle)) {
      _set(_form.copyWith(secondary: without(_form.secondary)));
    } else {
      _set(_form.copyWith(primary: [..._form.primary, muscle]));
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.appRead;
    final id = widget.id ?? 'user-exercise:${newId()}';
    final form = _form.copyWith(
      nameEn: _nameEn.text.trim(),
      nameZh: _nameZh.text.trim(),
      tags: [
        for (final tag in _tags.text.split(RegExp('[,，、]')))
          if (tag.trim().isNotEmpty) tag.trim(),
      ],
    );
    final saved = await app.attempt(() async {
      try {
        return await app.core.saveExercise(id, form, copiedFrom: widget.copiedFrom);
      } on ExerciseRefused catch (refused) {
        if (mounted) setState(() => _problems = refused.problems);
        return null;
      }
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved != null) Navigator.of(context).pop(id);
  }

  /// The words of a problem when it is one of [kinds]: shown under its field.
  String? _wrong(Strings s, bool Function(ExerciseProblem problem) kinds) {
    final found = _problems.where(kinds).firstOrNull;
    return found == null ? null : s.exerciseProblem(found);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final form = _form;
    final name = _wrong(s, (p) => p is ExerciseProblemNoName || p is ExerciseProblemName);
    final stepped = form.load is! LoadMeaningBodyweight && form.load is! LoadMeaningBandResistance;
    return PageScaffold(
      layout: PageLayout.detail,
      bottomBar: Padding(
        padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_problems.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.x2),
                child: Text(
                  s.exerciseProblem(_problems.first),
                  key: const Key('exercise-problem'),
                  textAlign: TextAlign.center,
                  style: context.type.label.copyWith(color: context.tokens.danger),
                ),
              ),
            PrimaryButton(
              key: const Key('exercise-save'),
              label: s.ms('save'),
              onPressed: _busy ? null : _save,
            ),
          ],
        ),
      ),
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ms('ownExercise'),
          title: s.ms(widget.id == null ? 'newExercise' : 'editExercise'),
        ),
        for (final (key, label, controller) in [
          if (s.zh) ('name-zh', s.ms('nameZh'), _nameZh),
          ('name-en', s.ms('nameEn'), _nameEn),
          if (!s.zh) ('name-zh', s.ms('nameZh'), _nameZh),
        ]) ...[
          FieldLabel(label),
          TextField(
            key: Key(key),
            controller: controller,
            maxLength: 80,
            style: context.type.body,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(counterText: '', error: _errorMark(name)),
            onChanged: (_) => setState(() => _problems = const []),
          ),
          const SizedBox(height: Space.x4),
        ],
        const SizedBox(height: Space.x2),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('edit-equipment'),
              label: s.ms('fEquipment'),
              value: s.equipment(form.equipment),
              onTap: _chooseEquipment,
            ),
            SettingsRow(
              key: const Key('edit-movement'),
              label: s.ms('fMovement'),
              value: s.movement(form.movement),
              onTap: () async {
                final picked = await _choose(
                  s.ms('fMovement'),
                  movements,
                  form.movement,
                  s.movement,
                );
                if (picked != null) _set(_form.copyWith(movement: picked));
              },
            ),
            SettingsRow(
              key: const Key('edit-load'),
              label: s.ms('fLoad'),
              sub: s.loadMeaning(form.load),
              onTap: () async {
                final picked = await _choose(s.ms('fLoad'), loadMeanings, form.load, s.loadMeaning);
                if (picked != null) _set(_form.copyWith(load: picked));
              },
            ),
            if (stepped)
              SettingsRow(
                key: const Key('edit-step'),
                label: s.ms('fStep'),
                sub: s.ms('stepSub'),
                value: weightText(form.step),
                onTap: _typeStep,
              ),
          ],
        ),
        SectionLabel(s.ms('muscles')),
        _MuscleLegend(),
        const SizedBox(height: Space.x1),
        Wrap(
          spacing: Space.x2,
          children: [
            for (final muscle in muscles)
              MuscleChip(
                key: Key('muscle-${muscle.runtimeType}'),
                label: s.muscle(muscle),
                share: form.primary.contains(muscle)
                    ? MuscleShare.first
                    : form.secondary.contains(muscle)
                    ? MuscleShare.also
                    : MuscleShare.none,
                onTap: () => _turn(muscle),
              ),
          ],
        ),
        SectionLabel(s.ms('howDone')),
        FieldLabel(s.ms('fPosition')),
        _chips(positions, form.position, s.position, (one) => _set(form.copyWith(position: one))),
        const SizedBox(height: Space.x3),
        FieldLabel(s.ms('fSides')),
        FittinSegmented<Laterality>(
          value: form.laterality,
          options: [for (final one in lateralities) (one, s.laterality(one))],
          onChanged: (one) => _set(form.copyWith(laterality: one)),
        ),
        const SizedBox(height: Space.x2),
        if (!_more)
          Align(
            alignment: Alignment.centerLeft,
            child: TextAction(
              key: const Key('edit-more'),
              icon: Icons.expand_more_rounded,
              label: s.ms('moreDetails'),
              onPressed: () => setState(() => _more = true),
            ),
          )
        else ...[
          const SizedBox(height: Space.x3),
          FieldLabel(s.ms('fGrip')),
          _chips(grips, form.grip, s.grip, (one) => _set(form.copyWith(grip: one))),
          const SizedBox(height: Space.x3),
          FieldLabel(s.ms('fCounted')),
          FittinSegmented<Measurement>(
            value: form.measurement,
            options: [for (final one in measurements) (one, s.measurement(one))],
            onChanged: (one) => _set(form.copyWith(measurement: one)),
          ),
          const SizedBox(height: Space.x5),
          FieldLabel(s.ms('fSpecial')),
          Wrap(
            spacing: Space.x2,
            children: [
              for (final one in variations)
                FittinChip(
                  label: s.variation(one),
                  selected: one == form.variation,
                  onTap: () =>
                      _set(form.copyWith(variation: () => one == form.variation ? null : one)),
                ),
            ],
          ),
          const SizedBox(height: Space.x3),
          FieldLabel(s.ms('fDetails')),
          Wrap(
            spacing: Space.x2,
            children: [
              for (final one in techniques)
                FittinChip(
                  label: s.technique(one),
                  selected: form.techniques.contains(one),
                  onTap: form.techniques.contains(one) || form.techniques.length < _maxTechniques
                      ? () => _set(
                          form.copyWith(
                            techniques: form.techniques.contains(one)
                                ? [
                                    for (final had in form.techniques)
                                      if (had != one) had,
                                  ]
                                : [...form.techniques, one],
                          ),
                        )
                      : null,
                ),
            ],
          ),
          const SizedBox(height: Space.x3),
          FieldLabel(s.ms('fTags')),
          TextField(
            key: const Key('edit-tags'),
            controller: _tags,
            style: context.type.body,
            decoration: InputDecoration(
              hintText: s.ms('tagsHint'),
              error: _errorMark(_wrong(s, (p) => p is ExerciseProblemTags)),
            ),
            onChanged: (_) => setState(() => _problems = const []),
          ),
        ],
      ],
    );
  }

  /// A red border; the words are over the button, where the thumb just was.
  static Widget? _errorMark(String? problem) => problem == null ? null : const SizedBox();

  Widget _chips<T>(List<T> all, T chosen, String Function(T) word, ValueChanged<T> onChanged) =>
      Wrap(
        spacing: Space.x2,
        children: [
          for (final one in all)
            FittinChip(label: word(one), selected: one == chosen, onTap: () => onChanged(one)),
        ],
      );
}

/// The label over a field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x1 + 2),
    child: Text(text, style: context.type.label.copyWith(color: context.tokens.fgDim)),
  );
}

enum MuscleShare { none, first, also }

/// Filled when it is trained first of all, an accent outline when it is trained too.
class MuscleChip extends StatelessWidget {
  const MuscleChip({super.key, required this.label, required this.share, this.onTap});

  final String label;
  final MuscleShare share;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final (fill, line, ink) = switch (share) {
      MuscleShare.none => (Colors.transparent, t.border, t.fgDim),
      MuscleShare.first => (t.accent, t.accent, t.accentInk),
      MuscleShare.also => (Colors.transparent, t.accent, t.accent),
    };
    final said = switch (share) {
      MuscleShare.none => label,
      MuscleShare.first => '$label, ${s.ms('trainedFirst')}',
      MuscleShare.also => '$label, ${s.ms('trainedToo')}',
    };
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      overlay: false,
      pressedScale: 0.95,
      semanticLabel: said,
      selected: share != MuscleShare.none,
      excludeChildSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Targets.min, minWidth: Targets.min),
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: Motion.of(context, Motion.small),
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(
                color: line,
                width: share == MuscleShare.none ? hairline(context) : 1,
              ),
            ),
            child: Text(
              label,
              style: context.type.label.copyWith(
                color: ink,
                fontWeight: share == MuscleShare.none ? FontWeight.w500 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MuscleLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final style = context.type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400);
    Widget item(String text, {required bool filled}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? t.accent : null,
            border: Border.all(color: t.accent),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: style),
      ],
    );
    return Wrap(
      spacing: Space.x4,
      runSpacing: Space.x1,
      children: [item(s.ms('tapOnce'), filled: true), item(s.ms('tapTwice'), filled: false)],
    );
  }
}
