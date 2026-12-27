// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Milestones {
  const Milestones({
    required this.chosen,
    required this.exercises,
  });

  static Milestones deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Milestones(
      chosen: deserializer.deserializeBool(),
      exercises: TraitHelpers.deserializeVectorExerciseCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Milestones bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Milestones.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final bool chosen;
  final List<ExerciseCard> exercises;

  Milestones copyWith({
    bool? chosen,
    List<ExerciseCard>? exercises,
  }) {
    return Milestones(
      chosen: chosen ?? this.chosen,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeBool(chosen);
    TraitHelpers.serializeVectorExerciseCard(exercises, serializer);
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

    return other is Milestones
      && chosen == other.chosen
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        chosen,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'chosen: $chosen, '
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'Milestones';
  }
}
