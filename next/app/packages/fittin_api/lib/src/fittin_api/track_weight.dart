// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TrackWeight {
  const TrackWeight({
    required this.track,
    required this.weight,
  });

  static TrackWeight deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TrackWeight(
      track: deserializer.deserializeString(),
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TrackWeight bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TrackWeight.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String track;
  final Weight weight;

  TrackWeight copyWith({
    String? track,
    Weight? weight,
  }) {
    return TrackWeight(
      track: track ?? this.track,
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(track);
    weight.serialize(serializer);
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

    return other is TrackWeight
      && track == other.track
      && weight == other.weight;
  }

  @override
  int get hashCode => Object.hash(
        track,
        weight,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'track: $track, '
        'weight: $weight'
        ')';
      return true;
    }());

    return fullString ?? 'TrackWeight';
  }
}
