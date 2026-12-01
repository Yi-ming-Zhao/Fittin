import 'dart:math' as math;
import 'models/training_plan.dart';
import 'weight_tools.dart';

/// Millimetres. Kilogram calibration plates follow the 3060350 series.
/// Pound and nonstandard plates are representative, not a manufacturer SKU.
typedef DiscShape = ({double diameter, double width, int color});
DiscShape discShape(double weight, String unit) {
  final known = <double, DiscShape>{
    25: (diameter: 450, width: 27, color: 0xffac2b33),
    20: (diameter: 450, width: 20, color: 0xff214e9b),
    15: (diameter: 400, width: 19, color: 0xffe2ae25),
    10: (diameter: 325, width: 19, color: 0xff246439),
    5: (diameter: 228, width: 20, color: 0xffdad8cd),
    2.5: (diameter: 190, width: 15, color: 0xff37383c),
    1.25: (diameter: 160, width: 12, color: 0xffaeb2b4),
  };
  if (unit == LoadUnits.kg && known.containsKey(weight)) return known[weight]!;
  final kg = unit == LoadUnits.lbs ? weight * 0.45359237 : weight;
  return (
    diameter: (95 + math.sqrt(kg) * 76).clamp(100, 450).toDouble(),
    width: (8 + kg * 0.78).clamp(9, 38).toDouble(),
    color: unit == LoadUnits.lbs ? 0xff525459 : 0xffaeb2b4,
  );
}

class MountedDisc {
  const MountedDisc(this.side, this.inner, this.outer, this.shape, this.weight);
  final int side;
  final double inner, outer, weight;
  final DiscShape shape;
}

class BarAssembly {
  BarAssembly(this.load) {
    final stock = [...load.platesPerSide]
      ..sort((a, b) => b.weight.compareTo(a.weight));
    double x = shoulder;
    final max = tip - collarWidth;
    for (final entry in stock) {
      final shape = discShape(entry.weight, load.unit);
      for (var i = 0; i < entry.count; i++) {
        if (x + shape.width > max) {
          overflow = true;
          break;
        }
        for (final side in [-1, 1]) {
          discs.add(
            MountedDisc(
              side,
              side * x,
              side * (x + shape.width),
              shape,
              entry.weight,
            ),
          );
        }
        x += shape.width;
      }
      if (overflow) break;
    }
    collarStart = x;
  }
  static const tip = 1100.0,
      shoulder = tip - 433,
      shaftDiameter = 29.0,
      sleeveDiameter = 50.0;
  final PlateBreakdownResult load;
  final discs = <MountedDisc>[];
  bool overflow = false;
  late final double collarStart;
  bool get weighted => load.collarEach > 0;
  double get collarWidth => weighted ? 60 : 30;
}
