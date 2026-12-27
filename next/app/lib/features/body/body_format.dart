/// Numbers of the body as they are shown.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';

/// How a value went, neither good nor bad: a lifter may want to gain or to lose. Null
/// before there are two values.
Widget? changeDelta(double? change, String unit, {String? over, String? overShort}) {
  if (change == null) return null;
  return Delta(
    change > 0
        ? Trend.up
        : change < 0
        ? Trend.down
        : Trend.flat,
    '${number(change.abs())}${unit == '%' ? '%' : ' $unit'}',
    over: over,
    overShort: overShort,
    neutral: true,
  );
}

/// "−0.3", "+0.6", "±0".
String signed(double change) =>
    change == 0 ? '±0' : '${change > 0 ? '+' : '−'}${number(change.abs())}';

List<TrendPoint> trendPoints(BodyValue value) => [
  for (final point in value.points)
    TrendPoint(at: point.at, value: point.value, average: point.average),
];
