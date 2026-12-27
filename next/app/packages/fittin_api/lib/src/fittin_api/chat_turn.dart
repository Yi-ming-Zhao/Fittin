// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ChatTurn {
  const ChatTurn({
    required this.chat,
    required this.items,
    required this.phase,
    this.call,
  });

  static ChatTurn deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatTurn(
      chat: deserializer.deserializeString(),
      items: TraitHelpers.deserializeVectorChatItem(deserializer),
      phase: ChatPhase.deserialize(deserializer),
      call: TraitHelpers.deserializeOptionAgentCall(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ChatTurn bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChatTurn.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String chat;
  final List<ChatItem> items;
  final ChatPhase phase;
  final AgentCall? call;

  ChatTurn copyWith({
    String? chat,
    List<ChatItem>? items,
    ChatPhase? phase,
    AgentCall? Function()? call,
  }) {
    return ChatTurn(
      chat: chat ?? this.chat,
      items: items ?? this.items,
      phase: phase ?? this.phase,
      call: call == null ? this.call : call(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(chat);
    TraitHelpers.serializeVectorChatItem(items, serializer);
    phase.serialize(serializer);
    TraitHelpers.serializeOptionAgentCall(call, serializer);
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

    return other is ChatTurn
      && chat == other.chat
      && listEquals(items, other.items)
      && phase == other.phase
      && call == other.call;
  }

  @override
  int get hashCode => Object.hash(
        chat,
        items,
        phase,
        call,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'chat: $chat, '
        'items: $items, '
        'phase: $phase, '
        'call: $call'
        ')';
      return true;
    }());

    return fullString ?? 'ChatTurn';
  }
}
