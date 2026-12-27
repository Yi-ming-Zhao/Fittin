// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Length {
  const Length({
    required this.value,
    required this.unit,
  });

  static Length deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Length(
      value: deserializer.deserializeFloat64(),
      unit: LengthUnit.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Length bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Length.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double value;
  final LengthUnit unit;

  Length copyWith({
    double? value,
    LengthUnit? unit,
  }) {
    return Length(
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

    return other is Length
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

    return fullString ?? 'Length';
  }
}
