// The Dart classes in packages/fittin_api must read and write exactly the bytes Rust does.
// The vectors are written by `cargo test -p fittin-api --test dart_package`.
import 'dart:io';
import 'dart:typed_data';

import 'package:fittin_api/fittin_api.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List unhex(String hex) => Uint8List.fromList([
  for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16),
]);

Weight kg(double value) => Weight(value: value, unit: const WeightUnitKg());

void main() {
  final vectors = <String, Uint8List>{
    for (final line in File('packages/fittin_api/test/vectors.txt').readAsLinesSync())
      if (line.trim().isNotEmpty)
        '${line.split(' ')[0]} ${line.split(' ')[1]}': unhex(
          line.split(' ').elementAtOrNull(2) ?? '',
        ),
  };

  // What some lines of the file must decode to, written out by hand. Every other line must
  // come back as the same bytes after Dart read it and wrote it again (the Rust test makes
  // sure the file holds every kind of every enum of the wire).
  final expected = <String, Object>{
    'request about': const RequestAbout(),
    'request settings': const RequestSettings(),
    'request set-unit': const RequestSetUnit(unit: WeightUnitLbs()),
    'request load-bar': RequestLoadBar(wanted: kg(101.3)),
    'response about': const ResponseAbout(
      value: About(
        version: '2.0.0',
        schema: 2,
        plans: [
          PlanName(id: 'gzclp', name: 'GZCLP'),
          PlanName(id: 'mine', name: '深蹲日 Squat day 💪'),
        ],
      ),
    ),
    'response about-empty': const ResponseAbout(
      value: About(version: '', schema: 0, plans: []),
    ),
    'response settings': const ResponseSettings(
      value: Settings(
        unit: WeightUnitLbs(),
        language: 'en',
        formula: FormulaEpley(),
        restSound: true,
        restVibration: true,
        palettes: [],
      ),
    ),
    'response bar-load': ResponseBarLoad(
      value: BarLoad(
        wanted: kg(101.3),
        total: kg(102.5),
        bar: kg(20),
        perSide: [
          PlateCount(plate: kg(25), count: 1),
          const PlateCount(plate: Weight(value: 2.5, unit: WeightUnitLbs()), count: 4000000000),
        ],
      ),
    ),
    'response bad-request': const ResponseFailed(value: FailureBadRequest(detail: 'not a weight')),
    'response storage': const ResponseFailed(value: FailureStorage(detail: 'disk full')),
    'response bug': const ResponseFailed(value: FailureBug(detail: '')),
  };

  test('every value written out here is in the file Rust wrote', () {
    expect(vectors.keys.toSet().containsAll(expected.keys), isTrue);
    expect(vectors.length, greaterThan(expected.length));
  });

  for (final MapEntry(key: name, value: bytes) in vectors.entries) {
    test('$name: Dart writes again the bytes it read', () {
      final encoded = name.startsWith('request ')
          ? Request.bincodeDeserialize(bytes).bincodeSerialize()
          : Response.bincodeDeserialize(bytes).bincodeSerialize();
      expect(encoded, bytes);
    });
  }

  for (final MapEntry(key: name, value: value) in expected.entries) {
    test('$name: Dart reads what Rust wrote and writes the same bytes', () {
      final bytes = vectors[name]!;
      final decoded = name.startsWith('request ')
          ? Request.bincodeDeserialize(bytes)
          : Response.bincodeDeserialize(bytes);
      expect(decoded, value);
      final encoded = value is Request
          ? value.bincodeSerialize()
          : (value as Response).bincodeSerialize();
      expect(encoded, bytes);
    });
  }

  test('bytes left over, cut short or of an unknown kind are refused', () {
    final settings = vectors['response settings']!;
    expect(
      () => Response.bincodeDeserialize(Uint8List.fromList([...settings, 0])),
      throwsException,
    );
    expect(
      () => Response.bincodeDeserialize(settings.sublist(0, settings.length - 1)),
      throwsA(anything),
    );
    // Far past the last kind, so that new kinds do not make this one known.
    expect(() => Response.bincodeDeserialize(unhex('ff000000')), throwsException);
  });
}
