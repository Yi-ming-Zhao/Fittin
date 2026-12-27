/// Gyms and plates (new in 2.0; 1.6 only knew the weight of the bar): which gym the lifter
/// is in, its bars, plates and dumbbells, and what they make of a weight. A change counts at
/// once, for every weight the app suggests.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/common.dart' show MenuItem, PadKind, showPad;
import 'gym_drawing.dart';
import 'gym_sheets.dart';
import 'me_strings.dart';
import 'me_widgets.dart';

class GymsScreen extends StatefulWidget {
  const GymsScreen({super.key});

  @override
  State<GymsScreen> createState() => _GymsScreenState();
}

class _GymsScreenState extends State<GymsScreen> {
  List<GymView>? _gyms;
  GymSample? _sample;

  /// The bar of the sample; null for the main one.
  String? _bar;
  Failure? _failure;

  GymView get _gym => _gyms!.first;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final read = await readFor(app, app.core.gyms);
    if (read == null || !mounted) return;
    final (gyms, failure) = read;
    setState(() {
      _failure = failure;
      _gyms = gyms ?? _gyms;
    });
    if (gyms != null) await _show(usualSample(gyms.first.form.collarEach.unit));
  }

  /// Asks what the gym makes of [wanted], and shows it.
  Future<GymSample?> _show(Weight wanted, {Pick pick = const PickNearest()}) async {
    final app = context.appRead;
    final sample = await app.attempt(
      () => app.core.gymSample(_gym.form, bar: _bar, wanted: wanted, pick: pick),
    );
    if (sample != null && mounted) setState(() => _sample = sample);
    return sample;
  }

  void _answered(List<GymView> gyms) {
    final before = _gyms?.first;
    setState(() => _gyms = gyms);
    final now = gyms.first;
    if (!now.form.bars.any((bar) => bar.id == _bar)) _bar = null;
    final same = before?.id == now.id && before?.form.collarEach.unit == now.form.collarEach.unit;
    _show(
      same
          ? _sample?.weight ?? usualSample(now.form.collarEach.unit)
          : usualSample(now.form.collarEach.unit),
    );
    // Everything that is suggested may be another weight now.
    context.appRead.refreshHome();
  }

  /// Saves the gym in use as [form]. What is wrong with it is said, and nothing changes.
  Future<bool> _save(GymForm form) async {
    final app = context.appRead;
    final gyms = await saveGym(app, _gym.id, form);
    if (gyms == null || !mounted) return false;
    _answered(gyms);
    return true;
  }

  Future<void> _use(GymView gym) async {
    if (gym.active) return;
    final app = context.appRead;
    final gyms = await app.attempt(() => app.core.useGym(gym.id));
    if (gyms == null || !mounted) return;
    _answered(gyms);
    if (app.home?.open.isNotEmpty ?? false) app.say(app.s.ms('openMoved'));
  }

  Future<void> _add() async {
    final app = context.appRead;
    final name = await askGymName(context, title: app.s.ms('newGym'));
    if (name == null || !mounted) return;
    final id = 'gym:${newId()}';
    // It starts with what the gym in use has: less to type than an empty one.
    final saved = await saveGym(app, id, _gym.form.copyWith(name: name));
    if (saved == null || !mounted) return;
    final gyms = await app.attempt(() => app.core.useGym(id));
    if (gyms != null && mounted) _answered(gyms);
  }

  Future<void> _menu() async {
    final s = context.appRead.s;
    final choice = await showFittinSheet<String>(
      context,
      eyebrow: s.ms('gym'),
      title: _gym.form.name,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MenuItem(
            icon: Icons.edit_outlined,
            label: s.ms('rename'),
            onTap: () => Navigator.of(context).pop('rename'),
          ),
          MenuItem(
            icon: Icons.add_rounded,
            label: s.ms('newGym'),
            onTap: () => Navigator.of(context).pop('add'),
          ),
          MenuItem(
            icon: Icons.delete_outline_rounded,
            label: s.ms('deleteGym'),
            danger: true,
            onTap: _gym.saved ? () => Navigator.of(context).pop('delete') : null,
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'rename':
        final name = await askGymName(context, title: s.ms('rename'), name: _gym.form.name);
        if (name != null && mounted) await _save(_gym.form.copyWith(name: name));
      case 'add':
        await _add();
      case 'delete':
        await _delete();
    }
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final gone = _gym;
    final gyms = await app.attempt(() => app.core.deleteGym(gone.id));
    if (gyms == null || !mounted) return;
    _answered(gyms);
    app.say(
      app.s.ms('gymDeleted', {'name': gone.form.name}),
      action: app.s.t('undo'),
      onAction: () async {
        if (await saveGym(app, gone.id, gone.form) == null) return;
        final back = await app.attempt(() => app.core.useGym(gone.id));
        if (back != null && mounted) _answered(back);
      },
    );
  }

  Future<void> _typeSample() async {
    final s = context.appRead.s;
    final sample = _sample;
    if (sample == null) return;
    final result = await showPad(
      context,
      kind: PadKind.weight,
      title: s.ms('tryWeight'),
      value: sample.weight.value,
      unit: unitText(sample.weight.unit),
    );
    final value = result?.value;
    if (value == null || !mounted) return;
    final wanted = Weight(value: value, unit: sample.weight.unit);
    final found = await _show(wanted);
    if (found == null || !mounted || sameWeight(found.weight, wanted)) return;
    final app = context.appRead;
    app.say(app.s.ms('nearest', {'wanted': weightText(wanted), 'w': weightText(found.weight)}));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final gyms = _gyms;
    final failure = _failure;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ms('training'),
          title: s.ms('gymsTitle'),
          subtitle: s.ms('gymsSub'),
          trailing: [
            if (gyms != null)
              GlassIconButton(
                key: const Key('gym-menu'),
                icon: Icons.more_horiz_rounded,
                tooltip: s.t('menu'),
                onPressed: _menu,
              ),
          ],
        ),
        if (failure != null)
          PageFailure(title: s.ms('errGyms'), failure: failure, onRetry: _load)
        else if (gyms == null) ...[
          const SkeletonCard(lines: [0.3, 0.9, 0.5], height: 300),
          const SizedBox(height: Space.section),
          const SkeletonCard(lines: [0.4, 0.8, 0.8, 0.8], height: 260),
        ] else
          ..._content(s, gyms),
      ],
    );
  }

  List<Widget> _content(Strings s, List<GymView> gyms) {
    final form = gyms.first.form;
    return [
      if (gyms.length > 1) ...[
        ChipLine(
          children: [
            for (final gym in gyms)
              FittinChip(
                key: Key('use-${gym.id}'),
                label: gym.form.name,
                icon: gym.active ? Icons.check_rounded : null,
                selected: gym.active,
                onTap: () => _use(gym),
              ),
          ],
        ),
        const SizedBox(height: Space.x3),
      ],
      _SampleCard(
        form: form,
        sample: _sample,
        bar: _bar ?? form.mainBar,
        onBar: (bar) {
          _bar = bar;
          _show(_sample?.weight ?? usualSample(form.collarEach.unit));
        },
        onStep: (pick) => _show(_sample!.weight, pick: pick),
        onType: _typeSample,
      ),
      SectionLabel(s.ms('bars')),
      _bars(s, form),
      SectionLabel(s.ms('plates'), trailing: s.ms('platesHint')),
      _PlateWall(form: form, onSave: _save),
      SectionLabel(s.ms('handWeights')),
      RowGroup(
        children: [
          SettingsRow(
            key: const Key('gym-dumbbells'),
            label: s.ms('dumbbells'),
            sub: rowsText(s, form.dumbbells),
            onTap: () => showWeightRows(
              context,
              title: s.ms('dumbbells'),
              unit: form.collarEach.unit,
              rows: form.dumbbells,
              onSave: (rows) => _save(_gym.form.copyWith(dumbbells: rows)),
            ),
          ),
          SettingsRow(
            key: const Key('gym-kettlebells'),
            label: s.ms('kettlebells'),
            sub: rowsText(s, form.kettlebells),
            onTap: () => showWeightRows(
              context,
              title: s.ms('kettlebells'),
              unit: form.collarEach.unit,
              rows: form.kettlebells,
              onSave: (rows) => _save(_gym.form.copyWith(kettlebells: rows)),
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.x3),
      Text(
        s.ms('machinesNote'),
        style: context.type.label.copyWith(
          color: context.tokens.fgMuted,
          fontWeight: FontWeight.w400,
        ),
      ),
    ];
  }

  Widget _bars(Strings s, GymForm form) {
    String usedFor(BarForm bar) {
      final lifts = s.zh
          ? bar.exercises.map((lift) => lift.name).join('、')
          : bar.exercises.map((lift) => lift.name).join(', ');
      if (bar.id == form.mainBar) return s.ms(lifts.isEmpty ? 'everyLift' : 'everyOtherLift');
      return lifts.isEmpty ? s.ms('noLift') : lifts;
    }

    return RowGroup(
      children: [
        for (final bar in form.bars)
          SettingsRow(
            key: Key('bar-${bar.id}'),
            label: bar.name,
            sub: usedFor(bar),
            value: weightText(bar.weight),
            onTap: () => showBarSheet(context, form: form, bar: bar, onSave: _save),
          ),
        SettingsRow(
          key: const Key('gym-collars'),
          label: s.ms('collars'),
          value: form.collarEach.value == 0
              ? s.ms('notCounted')
              : s.ms('each', {'w': weightText(form.collarEach)}),
          onTap: () => showCollars(context, form: form, onSave: _save),
        ),
        SettingsRow(
          key: const Key('bar-add'),
          icon: Icons.add_rounded,
          label: s.ms('addBar'),
          chevron: false,
          onTap: () => showBarSheet(context, form: form, onSave: _save),
        ),
      ],
    );
  }
}

/// A weight on the bar as this gym loads it: − and + go to the next one that can be made.
class _SampleCard extends StatelessWidget {
  const _SampleCard({
    required this.form,
    required this.sample,
    required this.bar,
    required this.onBar,
    required this.onStep,
    required this.onType,
  });

  final GymForm form;
  final GymSample? sample;
  final String? bar;
  final ValueChanged<String> onBar;
  final ValueChanged<Pick> onStep;
  final VoidCallback onType;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final sample = this.sample;
    if (sample == null) return const SkeletonCard(lines: [0.3, 0.9, 0.5], height: 300);
    final plates = sample.plates;
    if (plates == null) {
      return FittinCard(
        child: EmptyState(
          icon: Icons.fitness_center_rounded,
          title: s.ms('noBarTitle'),
          body: s.ms('noBarBody'),
        ),
      );
    }
    final step = sample.step;
    return FittinCard(
      key: const Key('gym-sample'),
      glow: true,
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Eyebrow(s.ms('sample')),
          const SizedBox(height: Space.x4),
          PlateBar(plates: plates),
          const SizedBox(height: Space.x3),
          FittinStepper(
            value: number(sample.weight.value),
            unit: unitText(sample.weight.unit),
            minusLabel: s.ms('lighter'),
            plusLabel: s.ms('heavier'),
            valueLabel: s.ms('tryWeight'),
            onMinus: plates.perSide.isEmpty ? null : () => onStep(const PickLighter()),
            onPlus: step == null ? null : () => onStep(const PickHeavier()),
            onTapValue: onType,
          ),
          const SizedBox(height: Space.x2),
          Text(
            [
              if (step != null) s.ms('nextStep', {'w': weightText(step)}),
              s.ms('heaviest', {'w': weightText(sample.heaviest)}),
            ].join(' · '),
            textAlign: TextAlign.center,
            style: type.label.copyWith(color: t.fgMuted, fontFeatures: type.numInline.fontFeatures),
          ),
          if (form.bars.length > 1) ...[
            const SizedBox(height: Space.x3),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Space.x2,
              children: [
                for (final one in form.bars)
                  FittinChip(
                    key: Key('sample-${one.id}'),
                    label: one.name,
                    selected: one.id == bar,
                    onTap: () => onBar(one.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The sizes gyms have, heaviest first. A size of the other unit, or an odd one, comes from
/// the gym itself.
const _kiloSizes = <double>[25, 20, 15, 10, 5, 2.5, 1.25, 0.5, 0.25];
const _poundSizes = <double>[45, 35, 25, 10, 5, 2.5, 1.25];

/// Every size of plate as a plate, with how many pairs there are. The ones the gym does not
/// have are outlines. A tap changes one.
class _PlateWall extends StatelessWidget {
  const _PlateWall({required this.form, required this.onSave});

  final GymForm form;
  final Future<bool> Function(GymForm form) onSave;

  Future<void> _change(BuildContext context, PlatePairs stock) async {
    final pairs = await askPairs(context, stock);
    if (pairs == null) return;
    await onSave(form.copyWith(plates: _with(stock.plate, pairs)));
  }

  /// The plates of the gym with [pairs] of [plate]. The core puts them in order.
  List<PlatePairs> _with(Weight plate, int pairs) => [
    for (final stock in form.plates)
      if (!sameWeight(stock.plate, plate)) stock,
    PlatePairs(plate: plate, pairs: pairs),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final unit = form.collarEach.unit;
    final own = [
      for (final stock in form.plates)
        if (stock.plate.unit == unit) stock,
    ];
    final sizes = [
      ...[
        ...own,
        for (final size in isKg(unit) ? _kiloSizes : _poundSizes)
          if (!own.any((stock) => stock.plate.value == size))
            PlatePairs(
              plate: Weight(value: size, unit: unit),
              pairs: 0,
            ),
      ]..sort((a, b) => b.plate.value.compareTo(a.plate.value)),
      // Plates of the other unit come after them.
      for (final stock in form.plates)
        if (stock.plate.unit != unit) stock,
    ];
    return FittinCard(
      padding: const EdgeInsets.fromLTRB(Space.x2, Space.x4, Space.x2, Space.x2),
      child: LayoutBuilder(
        builder: (context, box) {
          final columns = box.maxWidth < 300 ? 3 : 4;
          final width = box.maxWidth / columns;
          return Wrap(
            runSpacing: Space.x2,
            children: [
              for (final stock in sizes)
                _PlateTile(
                  key: Key('plate-${number(stock.plate.value)}-${unitText(stock.plate.unit)}'),
                  stock: stock,
                  width: width,
                  otherUnit: stock.plate.unit != unit,
                  onTap: () => _change(context, stock),
                ),
              _AddSize(
                width: width,
                label: s.ms('otherSize'),
                onTap: () async {
                  final plate = await askPlate(context, unit);
                  if (plate == null || !context.mounted) return;
                  final known = sizes.where((stock) => sameWeight(stock.plate, plate)).firstOrNull;
                  await _change(context, known ?? PlatePairs(plate: plate, pairs: 0));
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlateTile extends StatelessWidget {
  const _PlateTile({
    super.key,
    required this.stock,
    required this.width,
    required this.otherUnit,
    required this.onTap,
  });

  final PlatePairs stock;
  final double width;

  /// A pound plate in a kilogram gym: its unit is written.
  final bool otherUnit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final none = stock.pairs == 0;
    final pairs = none ? s.ms('none') : s.mn('pairs', stock.pairs);
    return SizedBox(
      width: width,
      child: Pressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.inner),
        semanticLabel: '${weightText(stock.plate)}, $pairs',
        excludeChildSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.x1),
          child: Column(
            children: [
              PlatePicture(
                weight: stock.plate.value,
                unit: unitText(stock.plate.unit),
                missing: none,
              ),
              const SizedBox(height: Space.x1),
              Text(
                otherUnit ? weightText(stock.plate) : number(stock.plate.value),
                maxLines: 1,
                style: type
                    .numberAt(17, weight: FontWeight.w600)
                    .copyWith(color: none ? t.fgMuted : t.fg),
              ),
              Text(
                pairs,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.label.copyWith(
                  color: none ? t.fgFaint : t.fgDim,
                  fontFeatures: type.numInline.fontFeatures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddSize extends StatelessWidget {
  const _AddSize({required this.width, required this.label, required this.onTap});

  final double width;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      width: width,
      child: Pressable(
        key: const Key('plate-add'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.inner),
        semanticLabel: label,
        excludeChildSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.x1),
          child: Column(
            children: [
              SizedBox(height: 68, child: Icon(Icons.add_rounded, size: 24, color: t.fgDim)),
              const SizedBox(height: Space.x1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.label.copyWith(color: t.fgMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
