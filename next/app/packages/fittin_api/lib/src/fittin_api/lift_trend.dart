// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class LiftTrend {
  const LiftTrend({
    required this.exercise,
    required this.e1rm,
    this.change30d,
    required this.sessions,
    required this.lastAt,
  });

  static LiftTrend deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftTrend(
      exercise: ExerciseName.deserialize(deserializer),
      e1rm: Weight.deserialize(deserializer),
      change30d: TraitHelpers.deserializeOptionWeight(deserializer),
      sessions: deserializer.deserializeUint32(),
      lastAt: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static LiftTrend bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LiftTrend.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final Weight e1rm;
  final Weight? change30d;
  final int sessions;
  final double lastAt;

  LiftTrend copyWith({
    ExerciseName? exercise,
    Weight? e1rm,
    Weight? Function()? change30d,
    int? sessions,
    double? lastAt,
  }) {
    return LiftTrend(
      exercise: exercise ?? this.exercise,
      e1rm: e1rm ?? this.e1rm,
      change30d: change30d == null ? this.change30d : change30d(),
      sessions: sessions ?? this.sessions,
      lastAt: lastAt ?? this.lastAt,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    e1rm.serialize(serializer);
    TraitHelpers.serializeOptionWeight(change30d, serializer);
    serializer.serializeUint32(sessions);
    serializer.serializeFloat64(lastAt);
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

    return other is LiftTrend &&
        exercise == other.exercise &&
        e1rm == other.e1rm &&
        change30d == other.change30d &&
        sessions == other.sessions &&
        lastAt == other.lastAt;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        e1rm,
        change30d,
        sessions,
        lastAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'e1rm: $e1rm, '
          'change30d: $change30d, '
          'sessions: $sessions, '
          'lastAt: $lastAt'
          ')';
      return true;
    }());

    return fullString ?? 'LiftTrend';
  }
}
