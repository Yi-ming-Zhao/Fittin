// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Load {
  const Load({
    required this.weight,
    required this.exact,
    required this.why,
    this.plates,
  });

  static Load deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Load(
      weight: Weight.deserialize(deserializer),
      exact: Weight.deserialize(deserializer),
      why: Why.deserialize(deserializer),
      plates: TraitHelpers.deserializeOptionPlates(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Load bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Load.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight weight;
  final Weight exact;
  final Why why;
  final Plates? plates;

  Load copyWith({
    Weight? weight,
    Weight? exact,
    Why? why,
    Plates? Function()? plates,
  }) {
    return Load(
      weight: weight ?? this.weight,
      exact: exact ?? this.exact,
      why: why ?? this.why,
      plates: plates == null ? this.plates : plates(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    weight.serialize(serializer);
    exact.serialize(serializer);
    why.serialize(serializer);
    TraitHelpers.serializeOptionPlates(plates, serializer);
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

    return other is Load &&
        weight == other.weight &&
        exact == other.exact &&
        why == other.why &&
        plates == other.plates;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        exact,
        why,
        plates,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'weight: $weight, '
          'exact: $exact, '
          'why: $why, '
          'plates: $plates'
          ')';
      return true;
    }());

    return fullString ?? 'Load';
  }
}
