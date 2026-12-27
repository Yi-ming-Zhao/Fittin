// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ClipPlace {
  const ClipPlace({
    required this.workout,
    required this.set,
  });

  static ClipPlace deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ClipPlace(
      workout: deserializer.deserializeString(),
      set: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ClipPlace bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ClipPlace.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String workout;
  final String set;

  ClipPlace copyWith({
    String? workout,
    String? set,
  }) {
    return ClipPlace(
      workout: workout ?? this.workout,
      set: set ?? this.set,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(workout);
    serializer.serializeString(set);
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

    return other is ClipPlace
      && workout == other.workout
      && set == other.set;
  }

  @override
  int get hashCode => Object.hash(
        workout,
        set,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'workout: $workout, '
        'set: $set'
        ')';
      return true;
    }());

    return fullString ?? 'ClipPlace';
  }
}
