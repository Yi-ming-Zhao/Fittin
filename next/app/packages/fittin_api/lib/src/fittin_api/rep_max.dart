// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RepMax {
  const RepMax({
    required this.reps,
    required this.weight,
  });

  static RepMax deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RepMax(
      reps: deserializer.deserializeUint32(),
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RepMax bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RepMax.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int reps;
  final Weight weight;

  RepMax copyWith({
    int? reps,
    Weight? weight,
  }) {
    return RepMax(
      reps: reps ?? this.reps,
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(reps);
    weight.serialize(serializer);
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

    return other is RepMax
      && reps == other.reps
      && weight == other.weight;
  }

  @override
  int get hashCode => Object.hash(
        reps,
        weight,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'reps: $reps, '
        'weight: $weight'
        ')';
      return true;
    }());

    return fullString ?? 'RepMax';
  }
}
