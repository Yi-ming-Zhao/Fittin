// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Weight {
  const Weight({
    required this.value,
    required this.unit,
  });

  static Weight deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Weight(
      value: deserializer.deserializeFloat64(),
      unit: WeightUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Weight bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Weight.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double value;
  final WeightUnit unit;

  Weight copyWith({
    double? value,
    WeightUnit? unit,
  }) {
    return Weight(
      value: value ?? this.value,
      unit: unit ?? this.unit,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(value);
    unit.serialize(serializer);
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

    return other is Weight
      && value == other.value
      && unit == other.unit;
  }

  @override
  int get hashCode => Object.hash(
        value,
        unit,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value, '
        'unit: $unit'
        ')';
      return true;
    }());

    return fullString ?? 'Weight';
  }
}
