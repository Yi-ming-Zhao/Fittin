// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class GymSample {
  const GymSample({
    required this.weight,
    this.plates,
    this.step,
    required this.heaviest,
  });

  static GymSample deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymSample(
      weight: Weight.deserialize(deserializer),
      plates: TraitHelpers.deserializeOptionPlates(deserializer),
      step: TraitHelpers.deserializeOptionWeight(deserializer),
      heaviest: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static GymSample bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = GymSample.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight weight;
  final Plates? plates;
  final Weight? step;
  final Weight heaviest;

  GymSample copyWith({
    Weight? weight,
    Plates? Function()? plates,
    Weight? Function()? step,
    Weight? heaviest,
  }) {
    return GymSample(
      weight: weight ?? this.weight,
      plates: plates == null ? this.plates : plates(),
      step: step == null ? this.step : step(),
      heaviest: heaviest ?? this.heaviest,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    weight.serialize(serializer);
    TraitHelpers.serializeOptionPlates(plates, serializer);
    TraitHelpers.serializeOptionWeight(step, serializer);
    heaviest.serialize(serializer);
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

    return other is GymSample &&
        weight == other.weight &&
        plates == other.plates &&
        step == other.step &&
        heaviest == other.heaviest;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        plates,
        step,
        heaviest,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'weight: $weight, '
          'plates: $plates, '
          'step: $step, '
          'heaviest: $heaviest'
          ')';
      return true;
    }());

    return fullString ?? 'GymSample';
  }
}
