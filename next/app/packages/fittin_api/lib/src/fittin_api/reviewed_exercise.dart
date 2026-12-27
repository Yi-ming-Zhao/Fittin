// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ReviewedExercise {
  const ReviewedExercise({
    required this.exercise,
    required this.setups,
  });

  static ReviewedExercise deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReviewedExercise(
      exercise: ExerciseName.deserialize(deserializer),
      setups: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ReviewedExercise bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ReviewedExercise.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final List<String> setups;

  ReviewedExercise copyWith({
    ExerciseName? exercise,
    List<String>? setups,
  }) {
    return ReviewedExercise(
      exercise: exercise ?? this.exercise,
      setups: setups ?? this.setups,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    TraitHelpers.serializeVectorStr(setups, serializer);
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

    return other is ReviewedExercise
      && exercise == other.exercise
      && listEquals(setups, other.setups);
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        setups,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'setups: $setups'
        ')';
      return true;
    }());

    return fullString ?? 'ReviewedExercise';
  }
}
