// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentCall {
  const AgentCall({
    required this.id,
    required this.url,
    required this.body,
    required this.waitMs,
  });

  static AgentCall deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentCall(
      id: deserializer.deserializeString(),
      url: deserializer.deserializeString(),
      body: deserializer.deserializeString(),
      waitMs: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentCall bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentCall.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String url;
  final String body;
  final int waitMs;

  AgentCall copyWith({
    String? id,
    String? url,
    String? body,
    int? waitMs,
  }) {
    return AgentCall(
      id: id ?? this.id,
      url: url ?? this.url,
      body: body ?? this.body,
      waitMs: waitMs ?? this.waitMs,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(url);
    serializer.serializeString(body);
    serializer.serializeUint32(waitMs);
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

    return other is AgentCall
      && id == other.id
      && url == other.url
      && body == other.body
      && waitMs == other.waitMs;
  }

  @override
  int get hashCode => Object.hash(
        id,
        url,
        body,
        waitMs,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'url: $url, '
        'body: $body, '
        'waitMs: $waitMs'
        ')';
      return true;
    }());

    return fullString ?? 'AgentCall';
  }
}
