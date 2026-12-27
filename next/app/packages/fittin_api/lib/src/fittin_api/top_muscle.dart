// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TopMuscle {
  const TopMuscle({
    required this.muscle,
    required this.sets,
  });

  static TopMuscle deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TopMuscle(
      muscle: Muscle.deserialize(deserializer),
      sets: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TopMuscle bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TopMuscle.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Muscle muscle;
  final double sets;

  TopMuscle copyWith({
    Muscle? muscle,
    double? sets,
  }) {
    return TopMuscle(
      muscle: muscle ?? this.muscle,
      sets: sets ?? this.sets,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    muscle.serialize(serializer);
    serializer.serializeFloat64(sets);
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

    return other is TopMuscle
      && muscle == other.muscle
      && sets == other.sets;
  }

  @override
  int get hashCode => Object.hash(
        muscle,
        sets,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'muscle: $muscle, '
        'sets: $sets'
        ')';
      return true;
    }());

    return fullString ?? 'TopMuscle';
  }
}
