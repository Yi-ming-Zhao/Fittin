/// The questions about a gym: its name, a bar, the collars, the pairs of a plate, the rows
/// of dumbbells.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/common.dart' show PadKind, showPad;
import 'exercise_picker.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

typedef SaveGym = Future<bool> Function(GymForm form);

/// Saves a gym. What is wrong with it is said in words; null then.
Future<List<GymView>?> saveGym(AppState app, String id, GymForm form) =>
    app.attempt<List<GymView>?>(() async {
      try {
        return await app.core.saveGym(id, form);
      } on GymRefused catch (refused) {
        app.say(gymProblemText(app.s, refused.problems.first));
        return null;
      }
    });

String gymProblemText(Strings s, GymProblem problem) => s.ms(switch (problem) {
  GymProblemName() => 'gpName',
  GymProblemBarName() => 'gpBarName',
  GymProblemPlates() => 'gpPlates',
  GymProblemDumbbells() || GymProblemKettlebells() => 'gpRows',
  GymProblemTooMany() => 'gpTooMany',
  _ => 'gpOther',
});

// ---- The name ----

Future<String?> askGymName(BuildContext context, {required String title, String name = ''}) =>
    showFittinSheet<String>(
      context,
      title: title,
      builder: (_) => _GymName(name: name),
    );

class _GymName extends StatefulWidget {
  const _GymName({required this.name});

  final String name;

  @override
  State<_GymName> createState() => _GymNameState();
}

class _GymNameState extends State<_GymName> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('gym-name'),
            controller: _name,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            style: context.type.body,
            decoration: InputDecoration(hintText: s.ms('gymNameHint'), counterText: ''),
            onSubmitted: (_) => _done(),
          ),
          if (widget.name.isEmpty) ...[
            const SizedBox(height: Space.x3),
            Text(
              s.ms('newGymBody'),
              style: context.type.label.copyWith(
                color: context.tokens.fgMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(height: Space.x5),
          ListenableBuilder(
            listenable: _name,
            builder: (context, _) => PrimaryButton(
              key: const Key('gym-name-save'),
              label: s.ms('save'),
              onPressed: _name.text.trim().isEmpty ? null : _done,
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Collars ----

Future<void> showCollars(
  BuildContext context, {
  required GymForm form,
  required SaveGym onSave,
}) async {
  final unit = form.collarEach.unit;
  final picked = await _askCollar(context, unit: unit, now: form.collarEach);
  if (picked != null) await onSave(form.copyWith(collarEach: picked));
}

/// The weight of one collar; 0 when it is not counted.
Future<Weight?> _askCollar(BuildContext context, {required WeightUnit unit, required Weight now}) {
  final usual = isKg(unit) ? const [0.0, 2.5] : const [0.0, 2.5, 5.0];
  return showFittinSheet<Weight>(
    context,
    title: context.appRead.s.ms('collars'),
    builder: (context) {
      final s = context.s;
      final odd = !usual.contains(now.value);
      return SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final value in usual) ...[
              ChoiceTile(
                key: Key('collar-${number(value)}'),
                title: value == 0
                    ? s.ms('notCounted')
                    : s.ms('each', {'w': weightText(Weight(value: value, unit: unit))}),
                sub: value == 0 ? s.ms('notCountedSub') : null,
                selected: now.value == value,
                onTap: () => Navigator.of(context).pop(Weight(value: value, unit: unit)),
              ),
              const SizedBox(height: Space.x2),
            ],
            ChoiceTile(
              key: const Key('collar-other'),
              title: odd ? s.ms('each', {'w': weightText(now)}) : s.ms('otherWeight'),
              selected: odd,
              onTap: () async {
                final typed = await showPad(
                  context,
                  kind: PadKind.weight,
                  title: s.ms('collars'),
                  unit: unitText(unit),
                  value: odd ? now.value : null,
                );
                if (typed?.value == null || !context.mounted) return;
                Navigator.of(context).pop(Weight(value: typed!.value!, unit: unit));
              },
            ),
          ],
        ),
      );
    },
  );
}

// ---- Plates ----

/// How many pairs of a plate there are; null when nothing was changed.
Future<int?> askPairs(BuildContext context, PlatePairs stock) => showFittinSheet<int>(
  context,
  eyebrow: context.appRead.s.ms('plates'),
  title: weightText(stock.plate),
  builder: (_) => _Pairs(stock: stock),
);

class _Pairs extends StatefulWidget {
  const _Pairs({required this.stock});

  final PlatePairs stock;

  @override
  State<_Pairs> createState() => _PairsState();
}

class _PairsState extends State<_Pairs> {
  // A size the gym did not have is one it gets.
  late int _pairs = widget.stock.pairs == 0 ? 1 : widget.stock.pairs;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final plate = widget.stock.plate;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: PlateDisc(
              weight: plate.value,
              kg: isKg(plate.unit),
              label: number(plate.value),
              size: 132,
              missing: _pairs == 0,
            ),
          ),
          const SizedBox(height: Space.x5),
          FittinStepper(
            value: '$_pairs',
            unit: s.ms(_pairs == 1 ? 'pairWord' : 'pairsWord'),
            minusLabel: s.ms('onePairLess'),
            plusLabel: s.ms('onePairMore'),
            onMinus: _pairs == 0 ? null : () => setState(() => _pairs--),
            onPlus: _pairs == 30 ? null : () => setState(() => _pairs++),
          ),
          const SizedBox(height: Space.x2),
          Text(
            s.ms('pairNote'),
            textAlign: TextAlign.center,
            style: context.type.label.copyWith(
              color: context.tokens.fgMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: Space.x5),
          PrimaryButton(
            key: const Key('pairs-save'),
            label: s.ms('save'),
            onPressed: () => Navigator.of(context).pop(_pairs),
          ),
        ],
      ),
    );
  }
}

/// A plate of a size that is not on the wall, in either unit.
Future<Weight?> askPlate(BuildContext context, WeightUnit unit) => showFittinSheet<Weight>(
  context,
  title: context.appRead.s.ms('otherSizeTitle'),
  builder: (_) => _OtherPlate(unit: unit),
);

class _OtherPlate extends StatefulWidget {
  const _OtherPlate({required this.unit});

  final WeightUnit unit;

  @override
  State<_OtherPlate> createState() => _OtherPlateState();
}

class _OtherPlateState extends State<_OtherPlate> {
  late WeightUnit _unit = widget.unit;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: NumberPad(
      unit: unitText(_unit),
      units: const ['kg', 'lb'],
      onUnit: (unit) =>
          setState(() => _unit = unit == 'kg' ? const WeightUnitKg() : const WeightUnitLbs()),
      maxDigits: 3,
      doneLabel: context.s.ms('next'),
      onDone: (text) {
        final value = double.tryParse(text);
        if (value == null || value <= 0) return;
        Navigator.of(context).pop(Weight(value: value, unit: _unit));
      },
    ),
  );
}

// ---- A bar ----

/// A bar of the gym, or a new one when [bar] is null.
Future<void> showBarSheet(
  BuildContext context, {
  required GymForm form,
  BarForm? bar,
  required SaveGym onSave,
}) => showFittinSheet<void>(
  context,
  eyebrow: form.name,
  title: context.appRead.s.ms(bar == null ? 'addBar' : 'aBar'),
  builder: (_) => _BarSheet(form: form, bar: bar, onSave: onSave),
);

class _BarSheet extends StatefulWidget {
  const _BarSheet({required this.form, required this.bar, required this.onSave});

  final GymForm form;
  final BarForm? bar;
  final SaveGym onSave;

  @override
  State<_BarSheet> createState() => _BarSheetState();
}

class _BarSheetState extends State<_BarSheet> {
  late final _name = TextEditingController(text: widget.bar?.name ?? '');
  late BarForm _bar =
      widget.bar ??
      BarForm(
        id: 'bar:${newId()}',
        name: '',
        weight: Weight(value: isKg(_unit) ? 20 : 45, unit: _unit),
        exercises: const [],
      );
  late bool _main = widget.form.mainBar == _bar.id || widget.form.bars.isEmpty;

  WeightUnit get _unit => widget.form.collarEach.unit;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _weigh() async {
    final s = context.appRead.s;
    final usual = isKg(_unit) ? const [20.0, 25.0, 15.0, 10.0] : const [45.0, 55.0, 35.0, 25.0];
    final typed = await showPad(
      context,
      kind: PadKind.weight,
      title: s.ms('barWeight'),
      unit: unitText(_unit),
      value: _bar.weight.value,
      chips: [for (final value in usual) (value, number(value))],
    );
    final value = typed?.value;
    if (value == null || !mounted) return;
    setState(
      () => _bar = _bar.copyWith(
        weight: Weight(value: value, unit: _unit),
      ),
    );
  }

  Future<void> _lifts() async {
    final picked = await pickExercises(
      context,
      title: context.appRead.s.ms('barLifts'),
      chosen: _bar.exercises,
      equipment: const EquipmentKindBarbell(),
    );
    if (picked == null || !mounted) return;
    setState(() => _bar = _bar.copyWith(exercises: picked));
  }

  Future<void> _save() async {
    final bar = _bar.copyWith(name: _name.text.trim());
    final others = [
      for (final one in widget.form.bars)
        if (one.id != bar.id)
          // A lift has one bar: this one takes it over.
          one.copyWith(
            exercises: [
              for (final lift in one.exercises)
                if (!bar.exercises.any((mine) => mine.id == lift.id)) lift,
            ],
          ),
    ];
    final was = widget.form.mainBar;
    final main = _main ? bar.id : (was == bar.id ? others.firstOrNull?.id : was);
    final saved = await widget.onSave(
      widget.form.copyWith(bars: [...others, bar], mainBar: () => main),
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final left = [
      for (final one in widget.form.bars)
        if (one.id != _bar.id) one,
    ];
    final was = widget.form.mainBar;
    final saved = await widget.onSave(
      widget.form.copyWith(bars: left, mainBar: () => was == _bar.id ? left.firstOrNull?.id : was),
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final names = s.ms('barNames').split('|');
    final lifts = s.zh
        ? _bar.exercises.map((lift) => lift.name).join('、')
        : _bar.exercises.map((lift) => lift.name).join(', ');
    final alone = widget.form.bars.every((one) => one.id == _bar.id);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('bar-name'),
            controller: _name,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            style: context.type.body,
            decoration: InputDecoration(hintText: s.ms('barNameHint'), counterText: ''),
          ),
          ListenableBuilder(
            listenable: _name,
            builder: (context, _) => ChipLine(
              children: [
                for (final name in names)
                  FittinChip(
                    label: name,
                    selected: _name.text.trim() == name,
                    onTap: () => _name.text = name,
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.x2),
          RowGroup(
            children: [
              SettingsRow(
                key: const Key('bar-weight'),
                label: s.ms('barWeight'),
                value: weightText(_bar.weight),
                onTap: _weigh,
              ),
              SettingsRow(
                key: const Key('bar-collars'),
                label: s.ms('itsCollars'),
                value: switch (_bar.collarEach) {
                  null => s.ms('asInGym'),
                  Weight(value: 0) => s.ms('notCounted'),
                  final Weight each => s.ms('each', {'w': weightText(each)}),
                },
                onTap: () async {
                  final each = await _askCollar(
                    context,
                    unit: _unit,
                    now: _bar.collarEach ?? widget.form.collarEach,
                  );
                  if (each == null || !mounted) return;
                  final same = sameWeight(each, widget.form.collarEach);
                  setState(() => _bar = _bar.copyWith(collarEach: () => same ? null : each));
                },
              ),
              if (!alone)
                SwitchRow(
                  key: const Key('bar-main'),
                  label: s.ms('mainBar'),
                  sub: s.ms('mainBarSub'),
                  value: _main,
                  onChanged: (on) => setState(() => _main = on),
                ),
              if (!alone || _bar.exercises.isNotEmpty)
                SettingsRow(
                  key: const Key('bar-lifts'),
                  label: s.ms('barLifts'),
                  sub: lifts.isEmpty ? s.ms('barLiftsNone') : lifts,
                  onTap: _lifts,
                ),
            ],
          ),
          const SizedBox(height: Space.x5),
          ListenableBuilder(
            listenable: _name,
            builder: (context, _) => PrimaryButton(
              key: const Key('bar-save'),
              label: s.ms('save'),
              onPressed: _name.text.trim().isEmpty ? null : _save,
            ),
          ),
          if (widget.bar != null) ...[
            const SizedBox(height: Space.x1),
            Center(
              child: TextAction(
                key: const Key('bar-delete'),
                label: s.ms('deleteBar'),
                danger: true,
                onPressed: _delete,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- Dumbbells and kettlebells ----

/// The rows of ready-made weights: from, to, and the step between them.
Future<void> showWeightRows(
  BuildContext context, {
  required String title,
  required WeightUnit unit,
  required List<WeightRow> rows,
  required Future<bool> Function(List<WeightRow> rows) onSave,
}) => showFittinSheet<void>(
  context,
  title: title,
  builder: (_) => _Rows(unit: unit, rows: rows, onSave: onSave),
);

class _Rows extends StatefulWidget {
  const _Rows({required this.unit, required this.rows, required this.onSave});

  final WeightUnit unit;
  final List<WeightRow> rows;
  final Future<bool> Function(List<WeightRow> rows) onSave;

  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState extends State<_Rows> {
  late final _rows = [...widget.rows];

  Weight _of(double value) => Weight(value: value, unit: widget.unit);

  Future<void> _type(int at, String what) async {
    final row = _rows[at];
    final now = switch (what) {
      'rowFrom' => row.first,
      'rowTo' => row.last,
      _ => row.step,
    };
    final typed = await showPad(
      context,
      kind: PadKind.weight,
      title: context.appRead.s.ms(what),
      unit: unitText(widget.unit),
      value: now.value,
    );
    final value = typed?.value;
    if (value == null || value <= 0 || !mounted) return;
    final to = _of(value);
    setState(
      () => _rows[at] = switch (what) {
        'rowFrom' => row.copyWith(first: to),
        'rowTo' => row.copyWith(last: to),
        _ => row.copyWith(step: to),
      },
    );
  }

  void _add() {
    final kilos = isKg(widget.unit);
    setState(
      () => _rows.add(
        WeightRow(
          first: _rows.lastOrNull?.last ?? _of(kilos ? 2.5 : 5),
          last: _of(kilos ? 50 : 100),
          step: _of(kilos ? 2.5 : 5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_rows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x3),
              child: Text(
                s.ms('rowsNone'),
                style: context.type.body.copyWith(color: context.tokens.fgDim),
              ),
            ),
          for (final (at, row) in _rows.indexed) ...[
            _RowCard(
              row: row,
              onType: (what) => _type(at, what),
              onRemove: () => setState(() => _rows.removeAt(at)),
            ),
            const SizedBox(height: Space.x2),
          ],
          Center(
            child: TextAction(
              key: const Key('row-add'),
              icon: Icons.add_rounded,
              label: s.ms(_rows.isEmpty ? 'rowFirst' : 'rowAdd'),
              onPressed: _add,
            ),
          ),
          const SizedBox(height: Space.x3),
          PrimaryButton(
            key: const Key('rows-save'),
            label: s.ms('save'),
            onPressed: () async {
              if (await widget.onSave(_rows) && context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

/// "From 12.5 to 50, every 2.5 kg": the three numbers can be tapped.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.row, required this.onType, required this.onRemove});

  final WeightRow row;
  final ValueChanged<String> onType;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    Widget cell(String what, Weight weight) => Expanded(
      child: Pressable(
        key: Key(what),
        onTap: () => onType(what),
        borderRadius: BorderRadius.circular(Radii.inner),
        semanticLabel: '${s.ms(what)} ${weightText(weight)}',
        excludeChildSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.x3, horizontal: Space.x1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(s.ms(what)),
              const SizedBox(height: 6),
              BigNum(number(weight.value), unit: unitText(weight.unit), size: NumSize.inline),
            ],
          ),
        ),
      ),
    );
    return FittinCard(
      padding: const EdgeInsets.only(left: Space.x3),
      child: Row(
        children: [
          cell('rowFrom', row.first),
          cell('rowTo', row.last),
          cell('rowStep', row.step),
          SizedBox.square(
            dimension: Targets.min,
            child: IconButton(
              tooltip: s.ms('rowRemove'),
              icon: Icon(Icons.close_rounded, size: 20, color: t.fgMuted),
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
