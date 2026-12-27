// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Rated {
  const Rated({
    required this.share,
    required this.hard,
  });

  static Rated deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Rated(
      share: deserializer.deserializeFloat64(),
      hard: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Rated bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Rated.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double share;
  final double hard;

  Rated copyWith({
    double? share,
    double? hard,
  }) {
    return Rated(
      share: share ?? this.share,
      hard: hard ?? this.hard,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(share);
    serializer.serializeFloat64(hard);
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

    return other is Rated
      && share == other.share
      && hard == other.hard;
  }

  @override
  int get hashCode => Object.hash(
        share,
        hard,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'share: $share, '
        'hard: $hard'
        ')';
      return true;
    }());

    return fullString ?? 'Rated';
  }
}
