/// The arithmetic of an axis: where a value stands, and which round numbers are written
/// beside it.
library;

import 'dart:math' as math;

/// A vertical axis with round numbers at its lines.
class NiceScale {
  const NiceScale._(this.min, this.max, this.ticks);

  /// An axis around [values], with about [lines] lines. [fromZero] for bars, whose length is
  /// the value; a line may start anywhere.
  factory NiceScale.around(Iterable<double> values, {int lines = 4, bool fromZero = false}) {
    var low = values.reduce(math.min), high = values.reduce(math.max);
    if (fromZero) {
      low = 0;
      if (high <= 0) high = 1;
    } else {
      // Air above and below, and more of it when all are alike: a change of half a kilogram
      // must not look like a jump.
      final air = math.max((high - low) * 0.12, math.max(high.abs() * 0.015, 0.5));
      low = math.max(0, low - air);
      high += air;
    }
    final step = _nice((high - low) / math.max(1, lines - 1));
    final first = (low / step).floorToDouble() * step;
    final last = (high / step - 1e-9).ceilToDouble() * step;
    final count = ((last - first) / step).round();
    return NiceScale._(first, last, [for (var i = 0; i <= count; i++) first + step * i]);
  }

  final double min, max;
  final List<double> ticks;

  /// From 0 at the bottom to 1 at the top.
  double share(double value) => ((value - min) / (max - min)).clamp(0.0, 1.0);

  /// 1, 2, 2.5 or 5 and zeros.
  static double _nice(double step) {
    final power = math.pow(10, (math.log(step) / math.ln10).floor()).toDouble();
    final first = step / power;
    final nice = first <= 1
        ? 1.0
        : first <= 2
        ? 2.0
        : first <= 2.5
        ? 2.5
        : first <= 5
        ? 5.0
        : 10.0;
    return nice * power;
  }
}

/// "160", "2.5": the number at a line of an axis.
String tickText(double value) {
  final text = value.toStringAsFixed(1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
