// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseUse {
  const ExerciseUse({
    required this.workouts,
    this.last,
    required this.programs,
  });

  static ExerciseUse deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseUse(
      workouts: deserializer.deserializeUint32(),
      last: TraitHelpers.deserializeOptionLastUse(deserializer),
      programs: TraitHelpers.deserializeVectorProgramUse(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseUse bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseUse.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int workouts;
  final LastUse? last;
  final List<ProgramUse> programs;

  ExerciseUse copyWith({
    int? workouts,
    LastUse? Function()? last,
    List<ProgramUse>? programs,
  }) {
    return ExerciseUse(
      workouts: workouts ?? this.workouts,
      last: last == null ? this.last : last(),
      programs: programs ?? this.programs,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(workouts);
    TraitHelpers.serializeOptionLastUse(last, serializer);
    TraitHelpers.serializeVectorProgramUse(programs, serializer);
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

    return other is ExerciseUse &&
        workouts == other.workouts &&
        last == other.last &&
        listEquals(programs, other.programs);
  }

  @override
  int get hashCode => Object.hash(
        workouts,
        last,
        programs,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'workouts: $workouts, '
          'last: $last, '
          'programs: $programs'
          ')';
      return true;
    }());

    return fullString ?? 'ExerciseUse';
  }
}
