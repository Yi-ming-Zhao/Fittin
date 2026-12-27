import 'dart:typed_data';

import 'package:fittin/bridge/core.dart';

/// Answers requests in Dart, so widget tests need no Rust. It keeps the unit like the real
/// core and loads a bar in steps of 2.5 kg or 5 lb with one made-up plate a side, which is
/// enough for screens.
class FakeChannel implements CoreChannel {
  WeightUnit unit = const WeightUnitKg();
  String language = 'en';
  final asked = <Request>[];

  /// Set to make every request fail the way an unreachable core does.
  String? unavailable;

  Response answer(Request request) => switch (request) {
    RequestAbout() => const ResponseAbout(
      value: About(
        version: 'fake',
        schema: 2,
        plans: [
          PlanName(id: 'gzclp', name: 'GZCLP'),
          PlanName(id: 'tsa', name: 'TSA 9 周'),
        ],
      ),
    ),
    RequestSettings() => ResponseSettings(
      value: Settings(
        unit: unit,
        language: language,
        formula: const FormulaEpley(),
        restSound: true,
        restVibration: true,
        palettes: const [],
      ),
    ),
    RequestSetUnit(unit: final chosen) => ResponseSettings(
      value: Settings(
        unit: unit = chosen,
        language: language,
        formula: const FormulaEpley(),
        restSound: true,
        restVibration: true,
        palettes: const [],
      ),
    ),
    RequestSetLanguage(language: final chosen) => ResponseSettings(
      value: Settings(
        unit: unit,
        language: language = chosen,
        formula: const FormulaEpley(),
        restSound: true,
        restVibration: true,
        palettes: const [],
      ),
    ),
    RequestLoadBar(:final wanted) => _load(wanted),
    _ => throw StateError('the fake does not know ${request.runtimeType}'),
  };

  Response _load(Weight wanted) {
    if (!wanted.value.isFinite || wanted.value < 0) {
      return const ResponseFailed(value: FailureBadRequest(detail: 'not a weight'));
    }
    final kg = wanted.unit is WeightUnitKg;
    final bar = kg ? 20.0 : 45.0;
    final step = kg ? 2.5 : 5.0;
    final side = ((wanted.value - bar) / step).round().clamp(0, 1000) * step / 2;
    Weight of(double value) => Weight(value: value, unit: wanted.unit);
    return ResponseBarLoad(
      value: BarLoad(
        wanted: wanted,
        total: of(bar + 2 * side),
        bar: of(bar),
        perSide: [if (side > 0) PlateCount(plate: of(side), count: 1)],
      ),
    );
  }

  @override
  Future<Uint8List> send(Uint8List request) async {
    final why = unavailable;
    if (why != null) throw CoreUnavailable(why);
    final decoded = Request.bincodeDeserialize(request);
    asked.add(decoded);
    return answer(decoded).bincodeSerialize();
  }

  @override
  Future<void> close() async => unavailable = 'the channel was closed';
}

/// The real core, made to fail on purpose.
class FailingChannel implements CoreChannel {
  FailingChannel(this.real);

  final CoreChannel real;

  /// How many of the next requests are answered with a storage failure.
  int failures = 0;

  @override
  Future<Uint8List> send(Uint8List request) async {
    if (failures > 0) {
      failures--;
      return const ResponseFailed(value: FailureStorage(detail: 'disk full')).bincodeSerialize();
    }
    return real.send(request);
  }

  @override
  Future<void> close() => real.close();
}
