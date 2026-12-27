// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ServerCall {
  const ServerCall({
    required this.path,
    required this.body,
  });

  static ServerCall deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ServerCall(
      path: deserializer.deserializeString(),
      body: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ServerCall bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ServerCall.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String path;
  final String body;

  ServerCall copyWith({
    String? path,
    String? body,
  }) {
    return ServerCall(
      path: path ?? this.path,
      body: body ?? this.body,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(path);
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

    return other is ServerCall
      && path == other.path
      && body == other.body;
  }

  @override
  int get hashCode => Object.hash(
        path,
        body,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'path: $path, '
        'body: $body'
        ')';
      return true;
    }());

    return fullString ?? 'ServerCall';
  }
}
