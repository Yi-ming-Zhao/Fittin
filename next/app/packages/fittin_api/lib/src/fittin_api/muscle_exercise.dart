// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MuscleExercise {
  const MuscleExercise({
    required this.exercise,
    required this.main,
    required this.hardSets,
    required this.sets,
  });

  static MuscleExercise deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleExercise(
      exercise: ExerciseName.deserialize(deserializer),
      main: deserializer.deserializeBool(),
      hardSets: deserializer.deserializeUint32(),
      sets: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MuscleExercise bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MuscleExercise.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final bool main;
  final int hardSets;
  final double sets;

  MuscleExercise copyWith({
    ExerciseName? exercise,
    bool? main,
    int? hardSets,
    double? sets,
  }) {
    return MuscleExercise(
      exercise: exercise ?? this.exercise,
      main: main ?? this.main,
      hardSets: hardSets ?? this.hardSets,
      sets: sets ?? this.sets,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    serializer.serializeBool(main);
    serializer.serializeUint32(hardSets);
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

    return other is MuscleExercise &&
        exercise == other.exercise &&
        main == other.main &&
        hardSets == other.hardSets &&
        sets == other.sets;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        main,
        hardSets,
        sets,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'main: $main, '
          'hardSets: $hardSets, '
          'sets: $sets'
          ')';
      return true;
    }());

    return fullString ?? 'MuscleExercise';
  }
}
