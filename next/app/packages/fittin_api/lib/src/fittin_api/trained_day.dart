// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TrainedDay {
  const TrainedDay({
    required this.date,
    required this.workouts,
    required this.volume,
    required this.shade,
  });

  static TrainedDay deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrainedDay(
      date: Date.deserialize(deserializer),
      workouts: deserializer.deserializeUint32(),
      volume: Weight.deserialize(deserializer),
      shade: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TrainedDay bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TrainedDay.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date date;
  final int workouts;
  final Weight volume;
  final double shade;

  TrainedDay copyWith({
    Date? date,
    int? workouts,
    Weight? volume,
    double? shade,
  }) {
    return TrainedDay(
      date: date ?? this.date,
      workouts: workouts ?? this.workouts,
      volume: volume ?? this.volume,
      shade: shade ?? this.shade,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    date.serialize(serializer);
    serializer.serializeUint32(workouts);
    volume.serialize(serializer);
    serializer.serializeFloat64(shade);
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

    return other is TrainedDay &&
        date == other.date &&
        workouts == other.workouts &&
        volume == other.volume &&
        shade == other.shade;
  }

  @override
  int get hashCode => Object.hash(
        date,
        workouts,
        volume,
        shade,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'date: $date, '
          'workouts: $workouts, '
          'volume: $volume, '
          'shade: $shade'
          ')';
      return true;
    }());

    return fullString ?? 'TrainedDay';
  }
}
