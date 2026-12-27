// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Choices {
  const Choices({
    required this.group,
    required this.exercises,
  });

  static Choices deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Choices(
      group: ChoiceGroup.deserialize(deserializer),
      exercises: TraitHelpers.deserializeVectorExerciseCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Choices bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Choices.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ChoiceGroup group;
  final List<ExerciseCard> exercises;

  Choices copyWith({
    ChoiceGroup? group,
    List<ExerciseCard>? exercises,
  }) {
    return Choices(
      group: group ?? this.group,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    group.serialize(serializer);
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

    return other is Choices
      && group == other.group
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        group,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'group: $group, '
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'Choices';
  }
}
