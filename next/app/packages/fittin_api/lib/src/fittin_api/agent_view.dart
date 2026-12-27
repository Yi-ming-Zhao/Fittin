// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class AgentView {
  const AgentView({
    this.setup,
    this.lastChat,
    required this.remembers,
    required this.preferences,
    required this.mostPreferences,
  });

  static AgentView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentView(
      setup: TraitHelpers.deserializeOptionAgentSetup(deserializer),
      lastChat: TraitHelpers.deserializeOptionStr(deserializer),
      remembers: deserializer.deserializeBool(),
      preferences: TraitHelpers.deserializeVectorAgentPreference(deserializer),
      mostPreferences: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static AgentView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final AgentSetup? setup;
  final String? lastChat;
  final bool remembers;
  final List<AgentPreference> preferences;
  final int mostPreferences;

  AgentView copyWith({
    AgentSetup? Function()? setup,
    String? Function()? lastChat,
    bool? remembers,
    List<AgentPreference>? preferences,
    int? mostPreferences,
  }) {
    return AgentView(
      setup: setup == null ? this.setup : setup(),
      lastChat: lastChat == null ? this.lastChat : lastChat(),
      remembers: remembers ?? this.remembers,
      preferences: preferences ?? this.preferences,
      mostPreferences: mostPreferences ?? this.mostPreferences,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionAgentSetup(setup, serializer);
    TraitHelpers.serializeOptionStr(lastChat, serializer);
    serializer.serializeBool(remembers);
    TraitHelpers.serializeVectorAgentPreference(preferences, serializer);
    serializer.serializeUint32(mostPreferences);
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

    return other is AgentView
      && setup == other.setup
      && lastChat == other.lastChat
      && remembers == other.remembers
      && listEquals(preferences, other.preferences)
      && mostPreferences == other.mostPreferences;
  }

  @override
  int get hashCode => Object.hash(
        setup,
        lastChat,
        remembers,
        preferences,
        mostPreferences,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'setup: $setup, '
        'lastChat: $lastChat, '
        'remembers: $remembers, '
        'preferences: $preferences, '
        'mostPreferences: $mostPreferences'
        ')';
      return true;
    }());

    return fullString ?? 'AgentView';
  }
}
