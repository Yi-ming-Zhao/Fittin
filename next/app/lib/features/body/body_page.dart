/// The body: the last weigh-in as the one big number, the line of its 7-day average, body
/// fat and waist, progress photos, and the log.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/workout_row.dart';
import 'body_api.dart';
import 'body_format.dart';
import 'body_strings.dart';
import 'check_in_screen.dart';
import 'check_in_strings.dart';
import 'measurement_sheet.dart';
import 'photos_section.dart';
import 'value_chart.dart';
import 'weigh_in_sheet.dart';
import 'weigh_ins_screen.dart';

class BodyPage extends StatefulWidget {
  const BodyPage({super.key});

  @override
  State<BodyPage> createState() => _BodyPageState();
}

class _BodyPageState extends State<BodyPage> {
  BodyView? _body;
  bool _failed = false;

  /// Days back from today in the charts; null for all.
  late int? _range = BodyRange.of(context.appRead);

  int? _version;

  /// Also after something was undone from its message.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.app.bodyVersion;
    if (version == _version) return;
    _version = version;
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final body = await app.attempt(() => app.core.body(days: _range), retry: again(_load));
    if (!mounted) return;
    setState(() {
      _body = body ?? _body;
      _failed = body == null;
    });
  }

  Future<void> _setRange(int? days) async {
    BodyRange.keep(context.appRead, days);
    _range = days;
    await _load();
  }

  Future<void> _setUnit(WeightUnit unit) async {
    final app = context.appRead;
    await app.attempt(() => app.core.setBodyUnit(unit));
    if (mounted) await _load();
  }

  Future<void> _weighIn() async {
    if (await showWeighIn(context, _body!) && mounted) await _load();
  }

  Future<void> _measure({MeasurementView? old, BodyField field = BodyField.weight}) async {
    if (await showMeasurement(context, _body!, old: old, field: field) && mounted) await _load();
  }

  Future<void> _openValue(BodyField field) async {
    final body = _body!;
    final value = field == BodyField.bodyFat ? body.bodyFat : body.waist;
    if (value.latest == null) return _measure(field: field);
    final measure = await showValueChart(context, field: field, range: _range);
    if (measure && mounted) await _measure(field: field);
  }

  Future<void> _openLog() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const WeighInsScreen()));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final body = _body;
    final w = BodyStrings(context.s);
    if (body == null) {
      return _failed
          ? OneColumn(
              child: FittinCard(
                child: ErrorState(title: w.errorTitle, body: w.errorBody, onRetry: _load),
              ),
            )
          : const OneColumn(child: _BodySkeleton());
    }
    final log = body.log;
    return TwoColumns(
      left: [
        if (body.weight.latest == null)
          FittinCard(
            highlight: true,
            glow: true,
            child: EmptyState(
              icon: Icons.monitor_weight_outlined,
              title: w.firstTitle,
              body: w.firstBody,
              action: w.weighIn,
              onAction: _weighIn,
              primary: true,
            ),
          )
        else
          _WeightCard(
            body: body,
            range: _range,
            onRange: _setRange,
            onUnit: _setUnit,
            onWeighIn: _weighIn,
          ),
        const SizedBox(height: Space.cardGap),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ValueCard(
                  key: const Key('body-fat'),
                  label: w.bodyFat,
                  value: body.bodyFat,
                  unit: '%',
                  onTap: () => _openValue(BodyField.bodyFat),
                ),
              ),
              const SizedBox(width: Space.cardGap),
              Expanded(
                child: _ValueCard(
                  key: const Key('waist'),
                  label: w.waist,
                  value: body.waist,
                  unit: w.lengthUnit(body.waistUnit),
                  onTap: () => _openValue(BodyField.waist),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.cardGap),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('check-in'),
              icon: Icons.lock_outline_rounded,
              label: CheckInStrings(context.s).title,
              sub: CheckInStrings(context.s).rowSub,
              onTap: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const CheckInScreen())),
            ),
          ],
        ),
      ],
      right: [
        PhotosSection(unit: unitText(body.unit)),
        if (log.isNotEmpty) ...[
          SectionLabel(
            w.logTitle,
            linkKey: const Key('log-all'),
            link: log.length > _shown ? w.all : null,
            onLink: log.length > _shown ? _openLog : null,
          ),
          WorkoutGroup(
            children: [
              for (final one in log.take(_shown))
                MeasurementRow(
                  key: Key('measurement-${one.id}'),
                  view: one,
                  body: body,
                  onTap: () => _measure(old: one),
                ),
            ],
          ),
        ],
      ],
    );
  }

  static const _shown = 5;
}

/// How far back the charts go, kept in the prefs.
abstract final class BodyRange {
  static int? of(AppState app) {
    final kept = app.device.prefs['bodyRange'];
    if (kept == 0) return null;
    return kept is int && BodyStrings.ranges.contains(kept) ? kept : 90;
  }

  static void keep(AppState app, int? days) {
    app.device.prefs['bodyRange'] = days ?? 0;
    app.device.savePrefs();
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({
    required this.body,
    required this.range,
    required this.onRange,
    required this.onUnit,
    required this.onWeighIn,
  });

  final BodyView body;
  final int? range;
  final ValueChanged<int?> onRange;
  final ValueChanged<WeightUnit> onUnit;
  final VoidCallback onWeighIn;

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final weight = body.weight;
    final unit = unitText(body.unit);
    return FittinCard(
      key: const Key('weight-card'),
      highlight: true,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Eyebrow(w.dayTime(weight.at!))),
              _UnitSwitch(unit: body.unit, onChanged: onUnit),
            ],
          ),
          BigNum(number(weight.latest!), key: const Key('weight'), unit: unit, size: NumSize.hero),
          if (weight.change != null) ...[
            const SizedBox(height: Space.x2),
            changeDelta(
              weight.change,
              unit,
              over: w.since(weight.beforeAt!),
              overShort: w.sinceShort(weight.beforeAt!),
            )!,
          ],
          const SizedBox(height: Space.x5),
          if (body.log.where((one) => one.weight != null).length < 2)
            Text(w.oneMore, style: context.type.body.copyWith(color: context.tokens.fgMuted))
          else ...[
            _Averages(value: weight, unit: unit),
            const SizedBox(height: Space.x5),
            ValueChart(value: weight, what: w.bodyweight, unit: unit),
            const SizedBox(height: Space.x2),
            RangeChips(range: range, onChanged: onRange),
          ],
          const SizedBox(height: Space.x4),
          PrimaryButton(
            key: const Key('weigh-in'),
            label: w.weighIn,
            icon: Icons.add_rounded,
            onPressed: onWeighIn,
          ),
        ],
      ),
    );
  }
}

/// kg or lb for this page alone.
class _UnitSwitch extends StatelessWidget {
  const _UnitSwitch({required this.unit, required this.onChanged});

  final WeightUnit unit;
  final ValueChanged<WeightUnit> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 104,
    child: FittinSegmented<bool>(
      key: const Key('body-unit'),
      value: isKg(unit),
      options: const [(true, 'kg'), (false, 'lb')],
      onChanged: (kg) => onChanged(kg ? const WeightUnitKg() : const WeightUnitLbs()),
    ),
  );
}

/// Where the weight goes: the average of seven days, and against the seven before.
class _Averages extends StatelessWidget {
  const _Averages({required this.value, required this.unit});

  final BodyValue value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    Widget fact(String label, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: Space.x2),
        child,
      ],
    );
    final quiet = type.label.copyWith(color: t.fgMuted);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: fact(
              w.average,
              value.average == null
                  ? Text(w.noAverage, style: quiet)
                  : BigNum(
                      number(value.average!),
                      key: const Key('weight-average'),
                      unit: unit,
                      size: NumSize.inline,
                    ),
            ),
          ),
          VerticalDivider(width: Space.x8, thickness: hairline(context), color: t.borderSubtle),
          Expanded(
            child: fact(
              w.weekChange,
              changeDelta(value.weekChange, unit) ?? Text('—', style: quiet),
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.onTap,
  });

  final String label;
  final BodyValue value;
  final String unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final latest = value.latest;
    return StatCard(
      label: label,
      value: latest == null ? '—' : number(latest),
      unit: unit,
      delta: changeDelta(value.change, unit),
      caption: latest == null ? w.add : shortDateText(context.s, at(value.at!)),
      onTap: onTap,
    );
  }
}

/// A line of the log.
class MeasurementRow extends StatelessWidget {
  const MeasurementRow({
    super.key,
    required this.view,
    required this.body,
    this.withMonth = true,
    this.onTap,
  });

  final MeasurementView view;

  /// For its units.
  final BodyView body;
  final bool withMonth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final weight = view.weight;
    final facts = [
      if (view.bodyFat != null) '${w.bodyFat} ${number(view.bodyFat!)}%',
      if (view.waist != null) '${w.waist} ${number(view.waist!)} ${w.lengthUnit(body.waistUnit)}',
      if (view.note.isNotEmpty) view.note.replaceAll('\n', ' '),
    ];
    return DayRow(
      at: view.at,
      withMonth: withMonth,
      title: weight == null ? facts.first : '',
      titleWidget: weight == null
          ? null
          : BigNum(number(weight), unit: unitText(body.unit), size: NumSize.inline),
      value: view.weightChange == null ? null : signed(view.weightChange!),
      lines: [
        [timeText(view.at), ...weight == null ? facts.skip(1) : facts].join(' · '),
      ],
      onTap: onTap,
    );
  }
}

class _BodySkeleton extends StatelessWidget {
  const _BodySkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SkeletonCard(height: 520, lines: [0.34, 0.62, 0.4]),
      SizedBox(height: Space.cardGap),
      Row(
        children: [
          Expanded(child: SkeletonCard(height: 132)),
          SizedBox(width: Space.cardGap),
          Expanded(child: SkeletonCard(height: 132)),
        ],
      ),
    ],
  );
}
