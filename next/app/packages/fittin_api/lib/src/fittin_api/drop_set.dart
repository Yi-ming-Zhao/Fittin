// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DropSet {
  const DropSet({
    this.weight,
    required this.reps,
  });

  static DropSet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DropSet(
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      reps: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DropSet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DropSet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight? weight;
  final int reps;

  DropSet copyWith({
    Weight? Function()? weight,
    int? reps,
  }) {
    return DropSet(
      weight: weight == null ? this.weight : weight(),
      reps: reps ?? this.reps,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionWeight(weight, serializer);
    serializer.serializeUint32(reps);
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

    return other is DropSet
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

    return fullString ?? 'DropSet';
  }
}
