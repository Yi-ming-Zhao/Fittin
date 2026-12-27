// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseWork {
  const ExerciseWork({
    required this.exercise,
    required this.group,
    required this.work,
    required this.workouts,
  });

  static ExerciseWork deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseWork(
      exercise: ExerciseName.deserialize(deserializer),
      group: LiftGroup.deserialize(deserializer),
      work: Work.deserialize(deserializer),
      workouts: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseWork bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseWork.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final LiftGroup group;
  final Work work;
  final int workouts;

  ExerciseWork copyWith({
    ExerciseName? exercise,
    LiftGroup? group,
    Work? work,
    int? workouts,
  }) {
    return ExerciseWork(
      exercise: exercise ?? this.exercise,
      group: group ?? this.group,
      work: work ?? this.work,
      workouts: workouts ?? this.workouts,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    group.serialize(serializer);
    work.serialize(serializer);
    serializer.serializeUint32(workouts);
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

    return other is ExerciseWork &&
        exercise == other.exercise &&
        group == other.group &&
        work == other.work &&
        workouts == other.workouts;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        group,
        work,
        workouts,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'group: $group, '
          'work: $work, '
          'workouts: $workouts'
          ')';
      return true;
    }());

    return fullString ?? 'ExerciseWork';
  }
}
