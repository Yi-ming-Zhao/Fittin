// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class LiftMax {
  const LiftMax({
    required this.lift,
    required this.max,
  });

  static LiftMax deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftMax(
      lift: deserializer.deserializeString(),
      max: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static LiftMax bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LiftMax.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String lift;
  final Weight max;

  LiftMax copyWith({
    String? lift,
    Weight? max,
  }) {
    return LiftMax(
      lift: lift ?? this.lift,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(lift);
    max.serialize(serializer);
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

    return other is LiftMax
      && lift == other.lift
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'lift: $lift, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'LiftMax';
  }
}
