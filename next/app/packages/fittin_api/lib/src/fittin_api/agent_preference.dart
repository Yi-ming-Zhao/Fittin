// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentPreference {
  const AgentPreference({
    required this.id,
    required this.text,
    required this.at,
  });

  static AgentPreference deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentPreference(
      id: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentPreference bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentPreference.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String text;
  final double at;

  AgentPreference copyWith({
    String? id,
    String? text,
    double? at,
  }) {
    return AgentPreference(
      id: id ?? this.id,
      text: text ?? this.text,
      at: at ?? this.at,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(text);
    serializer.serializeFloat64(at);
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

    return other is AgentPreference
      && id == other.id
      && text == other.text
      && at == other.at;
  }

  @override
  int get hashCode => Object.hash(
        id,
        text,
        at,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'text: $text, '
        'at: $at'
        ')';
      return true;
    }());

    return fullString ?? 'AgentPreference';
  }
}
