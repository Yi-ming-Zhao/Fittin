// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class SetRef {
  const SetRef({
    required this.workout,
    required this.set,
    required this.at,
    required this.done,
  });

  static SetRef deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SetRef(
      workout: deserializer.deserializeString(),
      set: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      done: DoneSet.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static SetRef bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = SetRef.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String workout;
  final String set;
  final double at;
  final DoneSet done;

  SetRef copyWith({
    String? workout,
    String? set,
    double? at,
    DoneSet? done,
  }) {
    return SetRef(
      workout: workout ?? this.workout,
      set: set ?? this.set,
      at: at ?? this.at,
      done: done ?? this.done,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(workout);
    serializer.serializeString(set);
    serializer.serializeFloat64(at);
    done.serialize(serializer);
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

    return other is SetRef &&
        workout == other.workout &&
        set == other.set &&
        at == other.at &&
        done == other.done;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        set,
        at,
        done,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'workout: $workout, '
          'set: $set, '
          'at: $at, '
          'done: $done'
          ')';
      return true;
    }());

    return fullString ?? 'SetRef';
  }
}
