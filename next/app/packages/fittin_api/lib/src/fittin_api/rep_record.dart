// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RepRecord {
  const RepRecord({
    required this.reps,
    required this.set,
    required this.covered,
  });

  static RepRecord deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RepRecord(
      reps: deserializer.deserializeUint32(),
      set: SetRef.deserialize(deserializer),
      covered: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RepRecord bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RepRecord.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int reps;
  final SetRef set;
  final bool covered;

  RepRecord copyWith({
    int? reps,
    SetRef? set,
    bool? covered,
  }) {
    return RepRecord(
      reps: reps ?? this.reps,
      set: set ?? this.set,
      covered: covered ?? this.covered,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(reps);
    set.serialize(serializer);
    serializer.serializeBool(covered);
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

    return other is RepRecord
      && reps == other.reps
      && set == other.set
      && covered == other.covered;
  }

  @override
  int get hashCode => Object.hash(
        reps,
        set,
        covered,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'reps: $reps, '
        'set: $set, '
        'covered: $covered'
        ')';
      return true;
    }());

    return fullString ?? 'RepRecord';
  }
}
