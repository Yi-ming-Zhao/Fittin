// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class StrengthPoint {
  const StrengthPoint({
    required this.set,
    required this.by,
    required this.e1rm,
    required this.three,
    required this.five,
  });

  static StrengthPoint deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StrengthPoint(
      set: SetRef.deserialize(deserializer),
      by: EstimatedBy.deserialize(deserializer),
      e1rm: Weight.deserialize(deserializer),
      three: Weight.deserialize(deserializer),
      five: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static StrengthPoint bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = StrengthPoint.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final SetRef set;
  final EstimatedBy by;
  final Weight e1rm;
  final Weight three;
  final Weight five;

  StrengthPoint copyWith({
    SetRef? set,
    EstimatedBy? by,
    Weight? e1rm,
    Weight? three,
    Weight? five,
  }) {
    return StrengthPoint(
      set: set ?? this.set,
      by: by ?? this.by,
      e1rm: e1rm ?? this.e1rm,
      three: three ?? this.three,
      five: five ?? this.five,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    set.serialize(serializer);
    by.serialize(serializer);
    e1rm.serialize(serializer);
    three.serialize(serializer);
    five.serialize(serializer);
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

    return other is StrengthPoint &&
        set == other.set &&
        by == other.by &&
        e1rm == other.e1rm &&
        three == other.three &&
        five == other.five;
  }

  @override
  int get hashCode => Object.hash(
        set,
        by,
        e1rm,
        three,
        five,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'set: $set, '
          'by: $by, '
          'e1rm: $e1rm, '
          'three: $three, '
          'five: $five'
          ')';
      return true;
    }());

    return fullString ?? 'StrengthPoint';
  }
}
