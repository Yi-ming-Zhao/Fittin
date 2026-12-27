// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class NewRecord {
  const NewRecord({
    required this.exercise,
    required this.set,
    required this.done,
    required this.kind,
  });

  static NewRecord deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = NewRecord(
      exercise: ExerciseName.deserialize(deserializer),
      set: deserializer.deserializeString(),
      done: DoneSet.deserialize(deserializer),
      kind: RecordKind.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static NewRecord bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = NewRecord.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final String set;
  final DoneSet done;
  final RecordKind kind;

  NewRecord copyWith({
    ExerciseName? exercise,
    String? set,
    DoneSet? done,
    RecordKind? kind,
  }) {
    return NewRecord(
      exercise: exercise ?? this.exercise,
      set: set ?? this.set,
      done: done ?? this.done,
      kind: kind ?? this.kind,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    serializer.serializeString(set);
    done.serialize(serializer);
    kind.serialize(serializer);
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

    return other is NewRecord &&
        exercise == other.exercise &&
        set == other.set &&
        done == other.done &&
        kind == other.kind;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        set,
        done,
        kind,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'set: $set, '
          'done: $done, '
          'kind: $kind'
          ')';
      return true;
    }());

    return fullString ?? 'NewRecord';
  }
}
