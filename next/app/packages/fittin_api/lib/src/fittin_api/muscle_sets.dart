// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MuscleSets {
  const MuscleSets({
    required this.muscle,
    required this.sets,
    required this.setsAWeek,
    required this.share,
    required this.exercises,
  });

  static MuscleSets deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleSets(
      muscle: Muscle.deserialize(deserializer),
      sets: deserializer.deserializeFloat64(),
      setsAWeek: deserializer.deserializeFloat64(),
      share: deserializer.deserializeFloat64(),
      exercises: TraitHelpers.deserializeVectorMuscleExercise(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MuscleSets bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MuscleSets.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Muscle muscle;
  final double sets;
  final double setsAWeek;
  final double share;
  final List<MuscleExercise> exercises;

  MuscleSets copyWith({
    Muscle? muscle,
    double? sets,
    double? setsAWeek,
    double? share,
    List<MuscleExercise>? exercises,
  }) {
    return MuscleSets(
      muscle: muscle ?? this.muscle,
      sets: sets ?? this.sets,
      setsAWeek: setsAWeek ?? this.setsAWeek,
      share: share ?? this.share,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    muscle.serialize(serializer);
    serializer.serializeFloat64(sets);
    serializer.serializeFloat64(setsAWeek);
    serializer.serializeFloat64(share);
    TraitHelpers.serializeVectorMuscleExercise(exercises, serializer);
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

    return other is MuscleSets &&
        muscle == other.muscle &&
        sets == other.sets &&
        setsAWeek == other.setsAWeek &&
        share == other.share &&
        listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        muscle,
        sets,
        setsAWeek,
        share,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'muscle: $muscle, '
          'sets: $sets, '
          'setsAWeek: $setsAWeek, '
          'share: $share, '
          'exercises: $exercises'
          ')';
      return true;
    }());

    return fullString ?? 'MuscleSets';
  }
}
