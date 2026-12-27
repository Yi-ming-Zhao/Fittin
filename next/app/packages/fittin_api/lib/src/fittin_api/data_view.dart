// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DataView {
  const DataView({
    required this.workouts,
    required this.sets,
    this.firstAt,
    required this.exercises,
  });

  static DataView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DataView(
      workouts: deserializer.deserializeUint32(),
      sets: deserializer.deserializeUint32(),
      firstAt: TraitHelpers.deserializeOptionF64(deserializer),
      exercises: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DataView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DataView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int workouts;
  final int sets;
  final double? firstAt;
  final int exercises;

  DataView copyWith({
    int? workouts,
    int? sets,
    double? Function()? firstAt,
    int? exercises,
  }) {
    return DataView(
      workouts: workouts ?? this.workouts,
      sets: sets ?? this.sets,
      firstAt: firstAt == null ? this.firstAt : firstAt(),
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(workouts);
    serializer.serializeUint32(sets);
    TraitHelpers.serializeOptionF64(firstAt, serializer);
    serializer.serializeUint32(exercises);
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

    return other is DataView &&
        workouts == other.workouts &&
        sets == other.sets &&
        firstAt == other.firstAt &&
        exercises == other.exercises;
  }

  @override
  int get hashCode => Object.hash(
        workouts,
        sets,
        firstAt,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'workouts: $workouts, '
          'sets: $sets, '
          'firstAt: $firstAt, '
          'exercises: $exercises'
          ')';
      return true;
    }());

    return fullString ?? 'DataView';
  }
}
