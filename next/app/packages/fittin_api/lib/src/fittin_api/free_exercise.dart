// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FreeExercise {
  const FreeExercise({
    required this.exercise,
    required this.sets,
    required this.reps,
    this.weight,
  });

  static FreeExercise deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FreeExercise(
      exercise: ExerciseName.deserialize(deserializer),
      sets: deserializer.deserializeUint32(),
      reps: deserializer.deserializeUint32(),
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FreeExercise bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FreeExercise.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final int sets;
  final int reps;
  final Weight? weight;

  FreeExercise copyWith({
    ExerciseName? exercise,
    int? sets,
    int? reps,
    Weight? Function()? weight,
  }) {
    return FreeExercise(
      exercise: exercise ?? this.exercise,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      weight: weight == null ? this.weight : weight(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    serializer.serializeUint32(sets);
    serializer.serializeUint32(reps);
    TraitHelpers.serializeOptionWeight(weight, serializer);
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

    return other is FreeExercise
      && exercise == other.exercise
      && sets == other.sets
      && reps == other.reps
      && weight == other.weight;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        sets,
        reps,
        weight,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'sets: $sets, '
        'reps: $reps, '
        'weight: $weight'
        ')';
      return true;
    }());

    return fullString ?? 'FreeExercise';
  }
}
