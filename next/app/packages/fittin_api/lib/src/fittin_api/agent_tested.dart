// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentTested {
  const AgentTested({
    required this.at,
    required this.tools,
  });

  static AgentTested deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentTested(
      at: deserializer.deserializeFloat64(),
      tools: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentTested bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentTested.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double at;
  final bool tools;

  AgentTested copyWith({
    double? at,
    bool? tools,
  }) {
    return AgentTested(
      at: at ?? this.at,
      tools: tools ?? this.tools,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(at);
    serializer.serializeBool(tools);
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

    return other is AgentTested
      && at == other.at
      && tools == other.tools;
  }

  @override
  int get hashCode => Object.hash(
        at,
        tools,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at, '
        'tools: $tools'
        ')';
      return true;
    }());

    return fullString ?? 'AgentTested';
  }
}
