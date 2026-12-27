// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class StoppedRun {
  const StoppedRun({
    required this.run,
    required this.startedAt,
    required this.endedAt,
    required this.workouts,
    required this.place,
    required this.weeks,
  });

  static StoppedRun deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StoppedRun(
      run: deserializer.deserializeString(),
      startedAt: deserializer.deserializeFloat64(),
      endedAt: deserializer.deserializeFloat64(),
      workouts: deserializer.deserializeUint32(),
      place: DayPlace.deserialize(deserializer),
      weeks: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static StoppedRun bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = StoppedRun.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String run;
  final double startedAt;
  final double endedAt;
  final int workouts;
  final DayPlace place;
  final int weeks;

  StoppedRun copyWith({
    String? run,
    double? startedAt,
    double? endedAt,
    int? workouts,
    DayPlace? place,
    int? weeks,
  }) {
    return StoppedRun(
      run: run ?? this.run,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      workouts: workouts ?? this.workouts,
      place: place ?? this.place,
      weeks: weeks ?? this.weeks,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(run);
    serializer.serializeFloat64(startedAt);
    serializer.serializeFloat64(endedAt);
    serializer.serializeUint32(workouts);
    place.serialize(serializer);
    serializer.serializeUint32(weeks);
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

    return other is StoppedRun &&
        run == other.run &&
        startedAt == other.startedAt &&
        endedAt == other.endedAt &&
        workouts == other.workouts &&
        place == other.place &&
        weeks == other.weeks;
  }

  @override
  int get hashCode => Object.hash(
        run,
        startedAt,
        endedAt,
        workouts,
        place,
        weeks,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'run: $run, '
          'startedAt: $startedAt, '
          'endedAt: $endedAt, '
          'workouts: $workouts, '
          'place: $place, '
          'weeks: $weeks'
          ')';
      return true;
    }());

    return fullString ?? 'StoppedRun';
  }
}
