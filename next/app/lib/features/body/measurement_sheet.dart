/// A whole measurement: weight, body fat, waist, a note, and when it was. New ones and old
/// ones; an old one can be deleted here, and that can be undone.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/number_form.dart';
import '../../widgets/when_row.dart';
import 'body_api.dart';
import 'body_strings.dart';

enum BodyField { weight, bodyFat, waist }

/// True when something was saved, deleted or brought back.
Future<bool> showMeasurement(
  BuildContext context,
  BodyView body, {
  MeasurementView? old,
  BodyField field = BodyField.weight,
}) async {
  final w = BodyStrings(context.appRead.s);
  final changed = await showFittinSheet<bool>(
    context,
    eyebrow: w.body,
    title: old == null ? w.newTitle : w.day(old.at),
    builder: (_) => _Measurement(body: body, old: old, field: field),
  );
  return changed ?? false;
}

class _Measurement extends StatefulWidget {
  const _Measurement({required this.body, required this.old, required this.field});

  final BodyView body;
  final MeasurementView? old;
  final BodyField field;

  @override
  State<_Measurement> createState() => _MeasurementState();
}

class _MeasurementState extends State<_Measurement> {
  late final _id = widget.old?.id ?? newId();
  late final _numbers = _fields();
  late int _active = widget.field.index;
  late final _note = TextEditingController(text: widget.old?.note ?? '');
  late DateTime _when = widget.old == null ? DateTime.now() : at(widget.old!.at);
  bool _moved = false;
  bool _fresh = true;
  List<MeasurementProblem> _problems = const [];

  List<FormNumber> _fields() {
    final w = BodyStrings(context.appRead.s);
    final old = widget.old;
    return [
      FormNumber(
        id: BodyField.weight,
        label: w.bodyweight,
        unit: unitText(widget.body.unit),
        value: old?.weight,
      ),
      FormNumber(
        id: BodyField.bodyFat,
        label: w.bodyFat,
        unit: '%',
        digits: 2,
        value: old?.bodyFat,
      ),
      FormNumber(
        id: BodyField.waist,
        label: w.waist,
        unit: w.lengthUnit(widget.body.waistUnit),
        digits: 3,
        value: old?.waist,
      ),
    ];
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// What was not changed is sent as it was entered, not as it is shown in another unit.
  MeasurementForm _form() {
    final old = widget.old;
    final body = widget.body;
    final [weight, fat, waist] = [for (final number in _numbers) number.value];
    return MeasurementForm(
      at: old != null && !_moved ? old.at : _when.millisecondsSinceEpoch.toDouble(),
      weight: weight == null
          ? null
          : weight == old?.weight
          ? old!.form.weight
          : Weight(value: weight, unit: body.unit),
      bodyFat: fat,
      waist: waist == null
          ? null
          : waist == old?.waist
          ? old!.form.waist
          : Length(value: waist, unit: body.waistUnit),
      note: _note.text,
    );
  }

  Future<void> _save() async {
    final app = context.appRead;
    final problems = await app.attempt(
      () => app.core.saveMeasurement(_id, _form()),
      retry: again(_save),
    );
    if (problems == null || !mounted) return;
    if (problems.isEmpty) return Navigator.of(context).pop(true);
    setState(() => _problems = problems);
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final w = BodyStrings(app.s);
    final gone = await app.attempt(() => app.core.deleteMeasurement(_id), retry: again(_delete));
    if (gone == null || !mounted) return;
    Navigator.of(context).pop(true);
    app.say(
      w.deleted,
      action: app.s.t('undo'),
      onAction: () async {
        await app.attempt(() => app.core.deleteMeasurement(_id, deleted: false));
        app.bodyChanged();
      },
    );
  }

  Future<void> _pickWhen() async {
    final picked = await pickMoment(context, _when);
    if (picked == null || !mounted) return;
    setState(() {
      _when = picked;
      _moved = true;
    });
  }

  String? _problem(BodyField field) {
    final w = BodyStrings(context.s);
    final kg = isKg(widget.body.unit);
    for (final problem in _problems) {
      final of = switch (problem) {
        MeasurementProblemWeight() => BodyField.weight,
        MeasurementProblemBodyFat() => BodyField.bodyFat,
        MeasurementProblemWaist() => BodyField.waist,
        _ => null,
      };
      if (of == field) return w.problem(problem, kg: kg);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = BodyStrings(s);
    final t = context.tokens;
    final when = _when.millisecondsSinceEpoch.toDouble();
    final general = _problems
        .where(
          (one) =>
              one is MeasurementProblemEmpty ||
              one is MeasurementProblemNote ||
              one is MeasurementProblemFuture,
        )
        .firstOrNull;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, number) in _numbers.indexed)
            FormNumberRow(
              key: Key('field-${(number.id as BodyField).name}'),
              number: number,
              active: i == _active,
              problem: _problem(number.id as BodyField),
              onTap: () => setState(() {
                _active = i;
                _fresh = true;
              }),
            ),
          Pressable(
            key: const Key('measurement-when'),
            onTap: _pickWhen,
            borderRadius: BorderRadius.circular(Radii.inner),
            semanticLabel: '${w.when}, ${w.dayTime(when)}',
            excludeChildSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Targets.min),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.x3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(w.when, style: context.type.heading.copyWith(color: t.fgDim)),
                    ),
                    Text(w.dayTime(when), style: context.type.body),
                    const SizedBox(width: Space.x1),
                    Icon(Icons.chevron_right_rounded, size: 20, color: t.fgMuted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.x2),
          TextField(
            key: const Key('measurement-note'),
            controller: _note,
            maxLength: 500,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: w.note, hintText: w.noteHint, counterText: ''),
          ),
          if (general != null) ...[
            const SizedBox(height: Space.x2),
            Text(
              w.problem(general, kg: isKg(widget.body.unit)),
              style: context.type.label.copyWith(color: t.danger),
            ),
          ],
          NumberKeys(
            onKey: (key) => setState(() {
              _numbers[_active].type(key, fresh: _fresh);
              _fresh = false;
              _problems = const [];
            }),
            action: w.save,
            actionIcon: Icons.check_rounded,
            actionKey: const Key('measurement-save'),
            onAction: _save,
          ),
          if (widget.old != null)
            TextAction(
              key: const Key('measurement-delete'),
              label: w.delete,
              icon: Icons.delete_outline_rounded,
              onPressed: _delete,
            ),
        ],
      ),
    );
  }
}
