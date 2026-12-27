// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ReviewedSet {
  const ReviewedSet({
    required this.exercise,
    required this.set,
    required this.number,
    required this.observed,
    required this.volume,
    required this.rated,
    required this.hard,
    required this.timed,
  });

  static ReviewedSet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReviewedSet(
      exercise: ExerciseName.deserialize(deserializer),
      set: SetRef.deserialize(deserializer),
      number: deserializer.deserializeUint32(),
      observed: Observed.deserialize(deserializer),
      volume: Weight.deserialize(deserializer),
      rated: deserializer.deserializeBool(),
      hard: deserializer.deserializeBool(),
      timed: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ReviewedSet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ReviewedSet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final SetRef set;
  final int number;
  final Observed observed;
  final Weight volume;
  final bool rated;
  final bool hard;
  final bool timed;

  ReviewedSet copyWith({
    ExerciseName? exercise,
    SetRef? set,
    int? number,
    Observed? observed,
    Weight? volume,
    bool? rated,
    bool? hard,
    bool? timed,
  }) {
    return ReviewedSet(
      exercise: exercise ?? this.exercise,
      set: set ?? this.set,
      number: number ?? this.number,
      observed: observed ?? this.observed,
      volume: volume ?? this.volume,
      rated: rated ?? this.rated,
      hard: hard ?? this.hard,
      timed: timed ?? this.timed,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    set.serialize(serializer);
    serializer.serializeUint32(number);
    observed.serialize(serializer);
    volume.serialize(serializer);
    serializer.serializeBool(rated);
    serializer.serializeBool(hard);
    serializer.serializeBool(timed);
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

    return other is ReviewedSet
      && exercise == other.exercise
      && set == other.set
      && number == other.number
      && observed == other.observed
      && volume == other.volume
      && rated == other.rated
      && hard == other.hard
      && timed == other.timed;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        set,
        number,
        observed,
        volume,
        rated,
        hard,
        timed,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'set: $set, '
        'number: $number, '
        'observed: $observed, '
        'volume: $volume, '
        'rated: $rated, '
        'hard: $hard, '
        'timed: $timed'
        ')';
      return true;
    }());

    return fullString ?? 'ReviewedSet';
  }
}
