// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BestSet {
  const BestSet({
    required this.exercise,
    required this.done,
    required this.e1rm,
  });

  static BestSet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BestSet(
      exercise: ExerciseName.deserialize(deserializer),
      done: DoneSet.deserialize(deserializer),
      e1rm: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BestSet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BestSet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final DoneSet done;
  final Weight e1rm;

  BestSet copyWith({
    ExerciseName? exercise,
    DoneSet? done,
    Weight? e1rm,
  }) {
    return BestSet(
      exercise: exercise ?? this.exercise,
      done: done ?? this.done,
      e1rm: e1rm ?? this.e1rm,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    done.serialize(serializer);
    e1rm.serialize(serializer);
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

    return other is BestSet &&
        exercise == other.exercise &&
        done == other.done &&
        e1rm == other.e1rm;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        done,
        e1rm,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'done: $done, '
          'e1rm: $e1rm'
          ')';
      return true;
    }());

    return fullString ?? 'BestSet';
  }
}
