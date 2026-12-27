// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Milestone {
  const Milestone({
    required this.exercise,
    required this.set,
    required this.kind,
    required this.gain,
    required this.daysAgo,
    required this.unread,
  });

  static Milestone deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Milestone(
      exercise: ExerciseName.deserialize(deserializer),
      set: SetRef.deserialize(deserializer),
      kind: RecordKind.deserialize(deserializer),
      gain: Weight.deserialize(deserializer),
      daysAgo: deserializer.deserializeUint32(),
      unread: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Milestone bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Milestone.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final SetRef set;
  final RecordKind kind;
  final Weight gain;
  final int daysAgo;
  final bool unread;

  Milestone copyWith({
    ExerciseName? exercise,
    SetRef? set,
    RecordKind? kind,
    Weight? gain,
    int? daysAgo,
    bool? unread,
  }) {
    return Milestone(
      exercise: exercise ?? this.exercise,
      set: set ?? this.set,
      kind: kind ?? this.kind,
      gain: gain ?? this.gain,
      daysAgo: daysAgo ?? this.daysAgo,
      unread: unread ?? this.unread,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    set.serialize(serializer);
    kind.serialize(serializer);
    gain.serialize(serializer);
    serializer.serializeUint32(daysAgo);
    serializer.serializeBool(unread);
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

    return other is Milestone &&
        exercise == other.exercise &&
        set == other.set &&
        kind == other.kind &&
        gain == other.gain &&
        daysAgo == other.daysAgo &&
        unread == other.unread;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        set,
        kind,
        gain,
        daysAgo,
        unread,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'set: $set, '
          'kind: $kind, '
          'gain: $gain, '
          'daysAgo: $daysAgo, '
          'unread: $unread'
          ')';
      return true;
    }());

    return fullString ?? 'Milestone';
  }
}
