// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TrainedWeek {
  const TrainedWeek({
    required this.first,
    required this.trainedDays,
    required this.workouts,
  });

  static TrainedWeek deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrainedWeek(
      first: Date.deserialize(deserializer),
      trainedDays: deserializer.deserializeUint32(),
      workouts: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TrainedWeek bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TrainedWeek.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date first;
  final int trainedDays;
  final int workouts;

  TrainedWeek copyWith({
    Date? first,
    int? trainedDays,
    int? workouts,
  }) {
    return TrainedWeek(
      first: first ?? this.first,
      trainedDays: trainedDays ?? this.trainedDays,
      workouts: workouts ?? this.workouts,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    first.serialize(serializer);
    serializer.serializeUint32(trainedDays);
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

    return other is TrainedWeek &&
        first == other.first &&
        trainedDays == other.trainedDays &&
        workouts == other.workouts;
  }

  @override
  int get hashCode => Object.hash(
        first,
        trainedDays,
        workouts,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'first: $first, '
          'trainedDays: $trainedDays, '
          'workouts: $workouts'
          ')';
      return true;
    }());

    return fullString ?? 'TrainedWeek';
  }
}
