// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ChatView {
  const ChatView({
    required this.card,
    required this.items,
    this.earlier,
    required this.phase,
  });

  static ChatView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatView(
      card: ChatCard.deserialize(deserializer),
      items: TraitHelpers.deserializeVectorChatItem(deserializer),
      earlier: TraitHelpers.deserializeOptionU32(deserializer),
      phase: ChatPhase.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ChatView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChatView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ChatCard card;
  final List<ChatItem> items;
  final int? earlier;
  final ChatPhase phase;

  ChatView copyWith({
    ChatCard? card,
    List<ChatItem>? items,
    int? Function()? earlier,
    ChatPhase? phase,
  }) {
    return ChatView(
      card: card ?? this.card,
      items: items ?? this.items,
      earlier: earlier == null ? this.earlier : earlier(),
      phase: phase ?? this.phase,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    card.serialize(serializer);
    TraitHelpers.serializeVectorChatItem(items, serializer);
    TraitHelpers.serializeOptionU32(earlier, serializer);
    phase.serialize(serializer);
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

    return other is ChatView
      && card == other.card
      && listEquals(items, other.items)
      && earlier == other.earlier
      && phase == other.phase;
  }

  @override
  int get hashCode => Object.hash(
        card,
        items,
        earlier,
        phase,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'card: $card, '
        'items: $items, '
        'earlier: $earlier, '
        'phase: $phase'
        ')';
      return true;
    }());

    return fullString ?? 'ChatView';
  }
}
