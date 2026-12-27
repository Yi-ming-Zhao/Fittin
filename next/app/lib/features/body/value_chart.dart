/// The chart of one value of the body with its ranges, on the page and in a sheet.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'body_api.dart';
import 'body_format.dart';
import 'body_strings.dart';
import 'measurement_sheet.dart';

class ValueChart extends StatelessWidget {
  const ValueChart({super.key, required this.value, required this.what, required this.unit});

  final BodyValue value;

  /// Its name, for screen readers.
  final String what;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = BodyStrings(s);
    final points = trendPoints(value);
    String text(double value) => '${number1(value)}${unit == '%' ? '%' : ' $unit'}';
    String date(double ms) => shortDateText(s, at(ms));
    if (points.isEmpty) {
      return SizedBox(
        height: 216,
        child: Center(
          child: Text(
            w.noneInRange,
            style: context.type.label.copyWith(color: context.tokens.fgMuted),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrendLegend(dots: w.dots, line: w.average),
        const SizedBox(height: Space.x3),
        TrendChart(
          points: points,
          axisText: number1,
          dateText: date,
          readout: (point) =>
              (text(point.value), '${date(point.at)} · ${w.averageOf(text(point.average))}'),
          semanticsLabel: w.chart(
            what,
            text(points.first.average),
            date(points.first.at),
            text(points.last.average),
            date(points.last.at),
          ),
        ),
      ],
    );
  }
}

class RangeChips extends StatelessWidget {
  const RangeChips({super.key, required this.range, required this.onChanged});

  final int? range;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    return Row(
      children: [
        for (final (i, days) in BodyStrings.ranges.indexed) ...[
          if (i > 0) const SizedBox(width: Space.x2),
          Expanded(
            child: FittinChip(
              key: Key('range-${days ?? 'all'}'),
              label: w.range(days),
              selected: days == range,
              onTap: () => onChanged(days),
            ),
          ),
        ],
      ],
    );
  }
}

/// Body fat or waist over time. True when the lifter wants to measure now.
Future<bool> showValueChart(
  BuildContext context, {
  required BodyField field,
  required int? range,
}) async {
  final w = BodyStrings(context.appRead.s);
  final measure = await showFittinSheet<bool>(
    context,
    eyebrow: w.body,
    title: field == BodyField.bodyFat ? w.bodyFat : w.waist,
    builder: (_) => _ValueSheet(field: field, range: range),
  );
  return measure ?? false;
}

class _ValueSheet extends StatefulWidget {
  const _ValueSheet({required this.field, required this.range});

  final BodyField field;
  final int? range;

  @override
  State<_ValueSheet> createState() => _ValueSheetState();
}

class _ValueSheetState extends State<_ValueSheet> {
  late int? _range = widget.range;
  BodyView? _body;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final body = await app.attempt(() => app.core.body(days: _range), retry: again(_load));
    if (mounted && body != null) setState(() => _body = body);
  }

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final body = _body;
    if (body == null) return const SkeletonCard(height: 360);
    final fat = widget.field == BodyField.bodyFat;
    final value = fat ? body.bodyFat : body.waist;
    final unit = fat ? '%' : w.lengthUnit(body.waistUnit);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigNum(number(value.latest!), unit: unit, size: NumSize.hero),
          if (value.change != null) ...[
            const SizedBox(height: Space.x2),
            changeDelta(
              value.change,
              unit,
              over: w.since(value.beforeAt!),
              overShort: w.sinceShort(value.beforeAt!),
            )!,
          ],
          const SizedBox(height: Space.x5),
          ValueChart(value: value, what: fat ? w.bodyFat : w.waist, unit: unit),
          const SizedBox(height: Space.x2),
          RangeChips(
            range: _range,
            onChanged: (days) {
              _range = days;
              _load();
            },
          ),
          const SizedBox(height: Space.x4),
          PrimaryButton(
            label: w.measure,
            icon: Icons.add_rounded,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
  }
}
