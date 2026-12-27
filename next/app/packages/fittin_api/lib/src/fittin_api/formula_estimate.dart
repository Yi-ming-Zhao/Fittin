// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FormulaEstimate {
  const FormulaEstimate({
    required this.formula,
    required this.e1rm,
  });

  static FormulaEstimate deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormulaEstimate(
      formula: Formula.deserialize(deserializer),
      e1rm: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FormulaEstimate bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FormulaEstimate.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Formula formula;
  final Weight e1rm;

  FormulaEstimate copyWith({
    Formula? formula,
    Weight? e1rm,
  }) {
    return FormulaEstimate(
      formula: formula ?? this.formula,
      e1rm: e1rm ?? this.e1rm,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    formula.serialize(serializer);
    e1rm.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is FormulaEstimate
      && formula == other.formula
      && e1rm == other.e1rm;
  }

  @override
  int get hashCode => Object.hash(
        formula,
        e1rm,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'formula: $formula, '
        'e1rm: $e1rm'
        ')';
      return true;
    }());

    return fullString ?? 'FormulaEstimate';
  }
}
