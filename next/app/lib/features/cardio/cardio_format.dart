/// Numbers and drawings of cardio as they are shown.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import 'cardio_strings.dart';

IconData cardioIcon(CardioIcon icon) => switch (icon) {
  CardioIconRun() => Icons.directions_run_rounded,
  CardioIconIncline() => Icons.hiking_rounded,
  CardioIconBike() => Icons.directions_bike_rounded,
  CardioIconRow() => Icons.rowing_rounded,
  CardioIconStairs() => Icons.stairs_rounded,
  CardioIconSwim() => Icons.pool_rounded,
  CardioIconElliptical() => Icons.all_inclusive_rounded,
  _ => Icons.favorite_outline_rounded,
};

const cardioIcons = <CardioIcon>[
  CardioIconRun(),
  CardioIconIncline(),
  CardioIconBike(),
  CardioIconRow(),
  CardioIconStairs(),
  CardioIconSwim(),
  CardioIconElliptical(),
  CardioIconGeneric(),
];

/// "5.29"; from 100 km on "123.4".
String kmNumber(double km) => km.toStringAsFixed(km < 99.995 ? 2 : 1);
String kmText(double km) => '${kmNumber(km)} km';

/// "28:10", "1:02:05".
String secondsText(double seconds) => clock(seconds.round());

/// "1 h 12 min", "48 min": the length of a week.
String longTime(Strings s, double seconds) {
  final minutes = (seconds / 60).round();
  final h = minutes ~/ 60, m = minutes % 60;
  if (h == 0) return s.zh ? '$m 分钟' : '$m min';
  if (m == 0) return s.zh ? '$h 小时' : '$h h';
  return s.zh ? '$h 小时 $m 分' : '$h h $m min';
}

String tempoUnit(Tempo tempo) => switch (tempo) {
  TempoKmPerHour() => 'km/h',
  TempoPer500m() => '/500 m',
  TempoPer100m() => '/100 m',
  _ => '/km',
};

/// How fast, as the sport says it: "5:20" with "/km", "24.3" with "km/h". Null when it is not
/// known.
(String, String)? tempoValue(Tempo tempo, {required double? pace, required double? speed}) {
  if (tempo is TempoKmPerHour) {
    return speed == null ? null : (number1(speed), 'km/h');
  }
  return pace == null ? null : (clock(pace.round()), tempoUnit(tempo));
}

String? tempoText(Tempo tempo, {required double? pace, required double? speed}) {
  final value = tempoValue(tempo, pace: pace, speed: speed);
  if (value == null) return null;
  return value.$2.startsWith('/') ? '${value.$1}${value.$2}' : '${value.$1} ${value.$2}';
}

/// The unit of a metric in a form or a list; empty where it has none.
String metricUnit(CardioMetric metric) => switch (metric) {
  CardioMetricDistance() => 'km',
  CardioMetricSpeed() => 'km/h',
  CardioMetricPace() => '/km',
  CardioMetricIncline() => '%',
  CardioMetricHeartRate() || CardioMetricMaxHeartRate() => 'bpm',
  CardioMetricCadence() || CardioMetricStrokes() => '/min',
  CardioMetricAscent() || CardioMetricPoolLength() => 'm',
  CardioMetricCalories() => 'kcal',
  CardioMetricPower() => 'W',
  _ => '',
};

bool isTime(CardioMetric metric) => metric is CardioMetricDuration || metric is CardioMetricPace;

/// Counted in whole numbers.
bool isWhole(CardioMetric metric) =>
    metric is CardioMetricHeartRate ||
    metric is CardioMetricMaxHeartRate ||
    metric is CardioMetricCadence ||
    metric is CardioMetricAscent ||
    metric is CardioMetricCalories ||
    metric is CardioMetricSteps ||
    metric is CardioMetricStrokes ||
    metric is CardioMetricPower;

/// The value and its unit in a list of facts. The pace of a record is for the distance its
/// sport counts in.
(String, String) metricValue(MetricValue value, Tempo tempo) {
  final metric = value.metric;
  final text = isTime(metric)
      ? clock(value.value.round())
      : metric is CardioMetricDistance
      ? kmNumber(value.value)
      : isWhole(metric)
      ? '${value.value.round()}'
      : number1(value.value);
  return (text, metric is CardioMetricPace ? tempoUnit(tempo) : metricUnit(metric));
}

String limitText(CardioMetric metric, double value) {
  final unit = metricUnit(metric);
  final text = isTime(metric) ? clock(value.ceil()) : number(value);
  return unit.isEmpty ? text : '$text ${unit.replaceFirst('/', '/ ').trim()}';
}

/// "5.29 km · 28:10": what a row says under the name.
List<String> cardLines(CardioCard card) => [
  [if (card.km != null) kmText(card.km!), secondsText(card.seconds)].join(' · '),
];

/// A size as people read it: "64 KB", "1.2 MB".
String bytesText(double bytes) =>
    bytes < 1e6 ? '${(bytes / 1000).ceil()} KB' : '${number1(bytes / 1e6)} MB';

String sourceLine(CardioStrings w, CardioCard card) => w.source(card.source);
