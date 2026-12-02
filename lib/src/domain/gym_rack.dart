import 'dart:convert';
import 'models/training_plan.dart';
import 'weight_tools.dart';

/// A bar and its plates need not use the same units. Plate stock counts BOTH sides.
class GymRack {
  GymRack({
    required this.name,
    required this.bar,
    required this.barUnit,
    required this.collarEach,
    required this.unit,
    required this.stock,
    this.step,
    this.dumbbells = const [],
    this.machines = const {},
  }) {
    if (name.trim().isEmpty ||
        name.length > 80 ||
        (step != null && (!step!.isFinite || step! <= 0 || step! > 50)) ||
        dumbbells.length > 100 ||
        dumbbells.any((v) => !v.isFinite || v <= 0 || v > 250) ||
        machines.length > 100 ||
        machines.entries.any(
          (e) =>
              e.key.trim().isEmpty ||
              e.key.length > 100 ||
              e.value.length > 300,
        ) ||
        !bar.isFinite ||
        bar <= 0 ||
        bar > 150 ||
        !collarEach.isFinite ||
        collarEach < 0 ||
        collarEach > 10 ||
        ![LoadUnits.kg, LoadUnits.lbs].contains(unit) ||
        ![LoadUnits.kg, LoadUnits.lbs].contains(barUnit) ||
        stock.length > 12 ||
        stock.entries.any(
          (p) =>
              !p.key.isFinite ||
              p.key <= 0 ||
              p.key > 100 ||
              p.value < 0 ||
              p.value > 40 ||
              (p.key * 100 - (p.key * 100).round()).abs() > 0.00001,
        )) {
      throw const FormatException('Invalid rack');
    }
  }
  final String name, barUnit, unit;
  final double bar, collarEach;
  final double? step;
  final List<double> dumbbells;
  final Map<String, String> machines;
  final Map<double, int> stock;
  Map<String, dynamic> toJson() => {
    'name': name,
    'bar': bar,
    'barUnit': barUnit,
    'unit': unit,
    'collarEach': collarEach,
    'step': step,
    'dumbbells': dumbbells,
    'machines': machines,
    'stock': {for (final e in stock.entries) e.key.toString(): e.value},
  };
  factory GymRack.fromJson(Map<String, dynamic> j) => GymRack(
    name: j['name'],
    step: (j['step'] as num?)?.toDouble(),
    dumbbells: ((j['dumbbells'] as List?) ?? [])
        .map((n) => (n as num).toDouble())
        .toList(),
    machines: Map<String, String>.from((j['machines'] as Map?) ?? {}),
    bar: (j['bar'] as num).toDouble(),
    barUnit: j['barUnit'],
    unit: j['unit'],
    collarEach: (j['collarEach'] as num).toDouble(),
    stock: (j['stock'] as Map).map(
      (k, v) => MapEntry(double.parse(k as String), v as int),
    ),
  );
  double nextLoad(
    double current,
    String displayUnit,
    int direction, {
    required bool dumbbell,
  }) {
    if (dumbbell && dumbbells.isNotEmpty) {
      final loads =
          dumbbells.map((d) => convertWeight(d, unit, displayUnit)).toList()
            ..sort();
      final found = direction > 0
          ? loads.where((v) => v > current + 0.00001).firstOrNull
          : loads.reversed.where((v) => v < current - 0.00001).firstOrNull;
      return found ?? current;
    }
    final increment = step == null
        ? (displayUnit == LoadUnits.lbs ? 5.0 : 2.5)
        : convertWeight(step!, unit, displayUnit);
    return (current + direction * increment)
        .clamp(0, double.infinity)
        .toDouble();
  }

  String encode() => jsonEncode(toJson());
  ({double actual, PlateBreakdownResult layout}) load(
    double target,
    String inputUnit,
  ) {
    final base = convertWeight(bar, barUnit, unit) + collarEach * 2;
    final perSide = ((convertWeight(target, inputUnit, unit) - base) * 50)
        .round()
        .clamp(0, 100000);
    final sizes = stock.keys.toList()..sort((a, b) => b.compareTo(a));
    final states = <int, List<int>>{0: []};
    for (final plate in sizes) {
      final cents = (plate * 100).round();
      for (var pair = 0; pair < stock[plate]! ~/ 2; pair++) {
        for (final s in states.entries.toList().reversed) {
          final next = s.key + cents;
          if (next > perSide + cents) continue;
          final previous = states[next];
          if (previous == null || previous.length > s.value.length + 1) {
            states[next] = [...s.value, cents];
          }
        }
      }
    }
    final best = states.keys.reduce((a, b) {
      final d = (a - perSide).abs() - (b - perSide).abs();
      return d < 0 || d == 0 && a < b ? a : b;
    });
    final plates = states[best]!;
    final actual = base + best / 50;
    return (
      actual: convertWeight(actual, unit, inputUnit),
      layout: PlateBreakdownResult(
        unit: unit,
        barWeight: convertWeight(bar, barUnit, unit),
        collarEach: collarEach,
        exact: (convertWeight(target, inputUnit, unit) - actual).abs() < 0.005,
        platesPerSide: [
          for (final s in sizes)
            if (plates.contains((s * 100).round()))
              PlateCount(
                weight: s,
                count: plates.where((p) => p == (s * 100).round()).length,
              ),
        ],
        unresolvedWeight: (actual - convertWeight(target, inputUnit, unit))
            .abs(),
      ),
    );
  }
}
