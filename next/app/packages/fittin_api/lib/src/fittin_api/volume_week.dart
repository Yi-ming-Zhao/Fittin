// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class VolumeWeek {
  const VolumeWeek({
    required this.first,
    required this.last,
    this.plan,
    required this.current,
    required this.workouts,
    required this.all,
    required this.squat,
    required this.bench,
    required this.deadlift,
    required this.other,
    required this.exercises,
  });

  static VolumeWeek deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VolumeWeek(
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      plan: TraitHelpers.deserializeOptionPlanWeek(deserializer),
      current: deserializer.deserializeBool(),
      workouts: TraitHelpers.deserializeVectorStr(deserializer),
      all: Work.deserialize(deserializer),
      squat: Work.deserialize(deserializer),
      bench: Work.deserialize(deserializer),
      deadlift: Work.deserialize(deserializer),
      other: Work.deserialize(deserializer),
      exercises: TraitHelpers.deserializeVectorExerciseWork(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static VolumeWeek bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = VolumeWeek.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date first;
  final Date last;
  final PlanWeek? plan;
  final bool current;
  final List<String> workouts;
  final Work all;
  final Work squat;
  final Work bench;
  final Work deadlift;
  final Work other;
  final List<ExerciseWork> exercises;

  VolumeWeek copyWith({
    Date? first,
    Date? last,
    PlanWeek? Function()? plan,
    bool? current,
    List<String>? workouts,
    Work? all,
    Work? squat,
    Work? bench,
    Work? deadlift,
    Work? other,
    List<ExerciseWork>? exercises,
  }) {
    return VolumeWeek(
      first: first ?? this.first,
      last: last ?? this.last,
      plan: plan == null ? this.plan : plan(),
      current: current ?? this.current,
      workouts: workouts ?? this.workouts,
      all: all ?? this.all,
      squat: squat ?? this.squat,
      bench: bench ?? this.bench,
      deadlift: deadlift ?? this.deadlift,
      other: other ?? this.other,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    first.serialize(serializer);
    last.serialize(serializer);
    TraitHelpers.serializeOptionPlanWeek(plan, serializer);
    serializer.serializeBool(current);
    TraitHelpers.serializeVectorStr(workouts, serializer);
    all.serialize(serializer);
    squat.serialize(serializer);
    bench.serialize(serializer);
    deadlift.serialize(serializer);
    other.serialize(serializer);
    TraitHelpers.serializeVectorExerciseWork(exercises, serializer);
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

    return other is VolumeWeek &&
        first == other.first &&
        last == other.last &&
        plan == other.plan &&
        current == other.current &&
        listEquals(workouts, other.workouts) &&
        all == other.all &&
        squat == other.squat &&
        bench == other.bench &&
        deadlift == other.deadlift &&
        other == other.other &&
        listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        plan,
        current,
        workouts,
        all,
        squat,
        bench,
        deadlift,
        other,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'first: $first, '
          'last: $last, '
          'plan: $plan, '
          'current: $current, '
          'workouts: $workouts, '
          'all: $all, '
          'squat: $squat, '
          'bench: $bench, '
          'deadlift: $deadlift, '
          'other: $other, '
          'exercises: $exercises'
          ')';
      return true;
    }());

    return fullString ?? 'VolumeWeek';
  }
}
