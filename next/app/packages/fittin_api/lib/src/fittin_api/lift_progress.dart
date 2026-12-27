// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class LiftProgress {
  const LiftProgress({
    required this.exercise,
    required this.sessions,
    this.lastAt,
    this.estimate,
    this.single,
    this.heaviest,
    this.stall,
    required this.points,
    required this.singles,
  });

  static LiftProgress deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftProgress(
      exercise: ExerciseName.deserialize(deserializer),
      sessions: deserializer.deserializeUint32(),
      lastAt: TraitHelpers.deserializeOptionF64(deserializer),
      estimate: TraitHelpers.deserializeOptionCurrentEstimate(deserializer),
      single: TraitHelpers.deserializeOptionSetRef(deserializer),
      heaviest: TraitHelpers.deserializeOptionSetRef(deserializer),
      stall: TraitHelpers.deserializeOptionStall(deserializer),
      points: TraitHelpers.deserializeVectorStrengthPoint(deserializer),
      singles: TraitHelpers.deserializeVectorSetRef(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static LiftProgress bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LiftProgress.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final int sessions;
  final double? lastAt;
  final CurrentEstimate? estimate;
  final SetRef? single;
  final SetRef? heaviest;
  final Stall? stall;
  final List<StrengthPoint> points;
  final List<SetRef> singles;

  LiftProgress copyWith({
    ExerciseName? exercise,
    int? sessions,
    double? Function()? lastAt,
    CurrentEstimate? Function()? estimate,
    SetRef? Function()? single,
    SetRef? Function()? heaviest,
    Stall? Function()? stall,
    List<StrengthPoint>? points,
    List<SetRef>? singles,
  }) {
    return LiftProgress(
      exercise: exercise ?? this.exercise,
      sessions: sessions ?? this.sessions,
      lastAt: lastAt == null ? this.lastAt : lastAt(),
      estimate: estimate == null ? this.estimate : estimate(),
      single: single == null ? this.single : single(),
      heaviest: heaviest == null ? this.heaviest : heaviest(),
      stall: stall == null ? this.stall : stall(),
      points: points ?? this.points,
      singles: singles ?? this.singles,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    serializer.serializeUint32(sessions);
    TraitHelpers.serializeOptionF64(lastAt, serializer);
    TraitHelpers.serializeOptionCurrentEstimate(estimate, serializer);
    TraitHelpers.serializeOptionSetRef(single, serializer);
    TraitHelpers.serializeOptionSetRef(heaviest, serializer);
    TraitHelpers.serializeOptionStall(stall, serializer);
    TraitHelpers.serializeVectorStrengthPoint(points, serializer);
    TraitHelpers.serializeVectorSetRef(singles, serializer);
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

    return other is LiftProgress &&
        exercise == other.exercise &&
        sessions == other.sessions &&
        lastAt == other.lastAt &&
        estimate == other.estimate &&
        single == other.single &&
        heaviest == other.heaviest &&
        stall == other.stall &&
        listEquals(points, other.points) &&
        listEquals(singles, other.singles);
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        sessions,
        lastAt,
        estimate,
        single,
        heaviest,
        stall,
        points,
        singles,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'sessions: $sessions, '
          'lastAt: $lastAt, '
          'estimate: $estimate, '
          'single: $single, '
          'heaviest: $heaviest, '
          'stall: $stall, '
          'points: $points, '
          'singles: $singles'
          ')';
      return true;
    }());

    return fullString ?? 'LiftProgress';
  }
}
