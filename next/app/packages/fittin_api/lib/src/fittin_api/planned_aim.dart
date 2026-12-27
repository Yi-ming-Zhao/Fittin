// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlannedAim {
  const PlannedAim({
    this.weight,
    required this.reps,
  });

  static PlannedAim deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlannedAim(
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      reps: Reps.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlannedAim bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlannedAim.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight? weight;
  final Reps reps;

  PlannedAim copyWith({
    Weight? Function()? weight,
    Reps? reps,
  }) {
    return PlannedAim(
      weight: weight == null ? this.weight : weight(),
      reps: reps ?? this.reps,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionWeight(weight, serializer);
    reps.serialize(serializer);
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

    return other is PlannedAim
      && weight == other.weight
      && reps == other.reps;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        reps,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weight: $weight, '
        'reps: $reps'
        ')';
      return true;
    }());

    return fullString ?? 'PlannedAim';
  }
}
