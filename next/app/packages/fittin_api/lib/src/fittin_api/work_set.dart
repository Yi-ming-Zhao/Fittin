// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class WorkSet {
  const WorkSet({
    required this.set,
    required this.done,
    required this.timed,
    required this.hard,
  });

  static WorkSet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WorkSet(
      set: deserializer.deserializeString(),
      done: DoneSet.deserialize(deserializer),
      timed: deserializer.deserializeBool(),
      hard: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static WorkSet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WorkSet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String set;
  final DoneSet done;
  final bool timed;
  final bool hard;

  WorkSet copyWith({
    String? set,
    DoneSet? done,
    bool? timed,
    bool? hard,
  }) {
    return WorkSet(
      set: set ?? this.set,
      done: done ?? this.done,
      timed: timed ?? this.timed,
      hard: hard ?? this.hard,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(set);
    done.serialize(serializer);
    serializer.serializeBool(timed);
    serializer.serializeBool(hard);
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

    return other is WorkSet &&
        set == other.set &&
        done == other.done &&
        timed == other.timed &&
        hard == other.hard;
  }

  @override
  int get hashCode => Object.hash(
        set,
        done,
        timed,
        hard,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'set: $set, '
          'done: $done, '
          'timed: $timed, '
          'hard: $hard'
          ')';
      return true;
    }());

    return fullString ?? 'WorkSet';
  }
}
