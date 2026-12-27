// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentSetup {
  const AgentSetup({
    required this.baseUrl,
    required this.host,
    required this.model,
    required this.contextTokens,
    this.tested,
  });

  static AgentSetup deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentSetup(
      baseUrl: deserializer.deserializeString(),
      host: deserializer.deserializeString(),
      model: deserializer.deserializeString(),
      contextTokens: deserializer.deserializeUint32(),
      tested: TraitHelpers.deserializeOptionAgentTested(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentSetup bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentSetup.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String baseUrl;
  final String host;
  final String model;
  final int contextTokens;
  final AgentTested? tested;

  AgentSetup copyWith({
    String? baseUrl,
    String? host,
    String? model,
    int? contextTokens,
    AgentTested? Function()? tested,
  }) {
    return AgentSetup(
      baseUrl: baseUrl ?? this.baseUrl,
      host: host ?? this.host,
      model: model ?? this.model,
      contextTokens: contextTokens ?? this.contextTokens,
      tested: tested == null ? this.tested : tested(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(baseUrl);
    serializer.serializeString(host);
    serializer.serializeString(model);
    serializer.serializeUint32(contextTokens);
    TraitHelpers.serializeOptionAgentTested(tested, serializer);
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

    return other is AgentSetup
      && baseUrl == other.baseUrl
      && host == other.host
      && model == other.model
      && contextTokens == other.contextTokens
      && tested == other.tested;
  }

  @override
  int get hashCode => Object.hash(
        baseUrl,
        host,
        model,
        contextTokens,
        tested,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'baseUrl: $baseUrl, '
        'host: $host, '
        'model: $model, '
        'contextTokens: $contextTokens, '
        'tested: $tested'
        ')';
      return true;
    }());

    return fullString ?? 'AgentSetup';
  }
}
