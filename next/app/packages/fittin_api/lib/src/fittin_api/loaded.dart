// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Loaded {
  const Loaded({
    this.weight,
    this.plates,
  });

  static Loaded deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Loaded(
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      plates: TraitHelpers.deserializeOptionPlates(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Loaded bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Loaded.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight? weight;
  final Plates? plates;

  Loaded copyWith({
    Weight? Function()? weight,
    Plates? Function()? plates,
  }) {
    return Loaded(
      weight: weight == null ? this.weight : weight(),
      plates: plates == null ? this.plates : plates(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionWeight(weight, serializer);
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

    return other is Loaded
      && weight == other.weight
      && plates == other.plates;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        plates,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weight: $weight, '
        'plates: $plates'
        ')';
      return true;
    }());

    return fullString ?? 'Loaded';
  }
}
