// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RoutePart {
  const RoutePart({
    required this.hash,
    required this.body,
  });

  static RoutePart deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RoutePart(
      hash: deserializer.deserializeString(),
      body: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RoutePart bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RoutePart.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String hash;
  final String body;

  RoutePart copyWith({
    String? hash,
    String? body,
  }) {
    return RoutePart(
      hash: hash ?? this.hash,
      body: body ?? this.body,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(hash);
    serializer.serializeString(body);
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

    return other is RoutePart
      && hash == other.hash
      && body == other.body;
  }

  @override
  int get hashCode => Object.hash(
        hash,
        body,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'hash: $hash, '
        'body: $body'
        ')';
      return true;
    }());

    return fullString ?? 'RoutePart';
  }
}
