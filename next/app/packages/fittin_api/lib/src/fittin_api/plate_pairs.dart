// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlatePairs {
  const PlatePairs({
    required this.plate,
    required this.pairs,
  });

  static PlatePairs deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlatePairs(
      plate: Weight.deserialize(deserializer),
      pairs: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlatePairs bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlatePairs.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight plate;
  final int pairs;

  PlatePairs copyWith({
    Weight? plate,
    int? pairs,
  }) {
    return PlatePairs(
      plate: plate ?? this.plate,
      pairs: pairs ?? this.pairs,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    plate.serialize(serializer);
    serializer.serializeUint32(pairs);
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

    return other is PlatePairs
      && plate == other.plate
      && pairs == other.pairs;
  }

  @override
  int get hashCode => Object.hash(
        plate,
        pairs,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'plate: $plate, '
        'pairs: $pairs'
        ')';
      return true;
    }());

    return fullString ?? 'PlatePairs';
  }
}
