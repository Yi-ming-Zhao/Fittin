// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentFault {
  const AgentFault({
    required this.kind,
    this.said,
  });

  static AgentFault deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFault(
      kind: AgentFaultKind.deserialize(deserializer),
      said: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentFault bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentFault.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final AgentFaultKind kind;
  final String? said;

  AgentFault copyWith({
    AgentFaultKind? kind,
    String? Function()? said,
  }) {
    return AgentFault(
      kind: kind ?? this.kind,
      said: said == null ? this.said : said(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    kind.serialize(serializer);
    TraitHelpers.serializeOptionStr(said, serializer);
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

    return other is AgentFault
      && kind == other.kind
      && said == other.said;
  }

  @override
  int get hashCode => Object.hash(
        kind,
        said,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'kind: $kind, '
        'said: $said'
        ')';
      return true;
    }());

    return fullString ?? 'AgentFault';
  }
}
