// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BodyPoint {
  const BodyPoint({
    required this.at,
    required this.value,
    required this.average,
  });

  static BodyPoint deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyPoint(
      at: deserializer.deserializeFloat64(),
      value: deserializer.deserializeFloat64(),
      average: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BodyPoint bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BodyPoint.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double at;
  final double value;
  final double average;

  BodyPoint copyWith({
    double? at,
    double? value,
    double? average,
  }) {
    return BodyPoint(
      at: at ?? this.at,
      value: value ?? this.value,
      average: average ?? this.average,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(value);
    serializer.serializeFloat64(average);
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

    return other is BodyPoint
      && at == other.at
      && value == other.value
      && average == other.average;
  }

  @override
  int get hashCode => Object.hash(
        at,
        value,
        average,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at, '
        'value: $value, '
        'average: $average'
        ')';
      return true;
    }());

    return fullString ?? 'BodyPoint';
  }
}
