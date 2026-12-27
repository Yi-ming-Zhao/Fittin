// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseDay {
  const ExerciseDay({
    required this.workout,
    required this.title,
    required this.at,
    required this.sets,
    this.e1rm,
    required this.volume,
    required this.milestone,
  });

  static ExerciseDay deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseDay(
      workout: deserializer.deserializeString(),
      title: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      sets: TraitHelpers.deserializeVectorWorkSet(deserializer),
      e1rm: TraitHelpers.deserializeOptionWeight(deserializer),
      volume: Weight.deserialize(deserializer),
      milestone: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseDay bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseDay.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String workout;
  final String title;
  final double at;
  final List<WorkSet> sets;
  final Weight? e1rm;
  final Weight volume;
  final bool milestone;

  ExerciseDay copyWith({
    String? workout,
    String? title,
    double? at,
    List<WorkSet>? sets,
    Weight? Function()? e1rm,
    Weight? volume,
    bool? milestone,
  }) {
    return ExerciseDay(
      workout: workout ?? this.workout,
      title: title ?? this.title,
      at: at ?? this.at,
      sets: sets ?? this.sets,
      e1rm: e1rm == null ? this.e1rm : e1rm(),
      volume: volume ?? this.volume,
      milestone: milestone ?? this.milestone,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(workout);
    serializer.serializeString(title);
    serializer.serializeFloat64(at);
    TraitHelpers.serializeVectorWorkSet(sets, serializer);
    TraitHelpers.serializeOptionWeight(e1rm, serializer);
    volume.serialize(serializer);
    serializer.serializeBool(milestone);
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

    return other is ExerciseDay &&
        workout == other.workout &&
        title == other.title &&
        at == other.at &&
        listEquals(sets, other.sets) &&
        e1rm == other.e1rm &&
        volume == other.volume &&
        milestone == other.milestone;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        title,
        at,
        sets,
        e1rm,
        volume,
        milestone,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'workout: $workout, '
          'title: $title, '
          'at: $at, '
          'sets: $sets, '
          'e1rm: $e1rm, '
          'volume: $volume, '
          'milestone: $milestone'
          ')';
      return true;
    }());

    return fullString ?? 'ExerciseDay';
  }
}
