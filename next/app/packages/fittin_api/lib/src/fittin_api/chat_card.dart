// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ChatCard {
  const ChatCard({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  static ChatCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatCard(
      id: deserializer.deserializeString(),
      title: deserializer.deserializeString(),
      updatedAt: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ChatCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChatCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String title;
  final double updatedAt;

  ChatCard copyWith({
    String? id,
    String? title,
    double? updatedAt,
  }) {
    return ChatCard(
      id: id ?? this.id,
      title: title ?? this.title,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(title);
    serializer.serializeFloat64(updatedAt);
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

    return other is ChatCard
      && id == other.id
      && title == other.title
      && updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        updatedAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'title: $title, '
        'updatedAt: $updatedAt'
        ')';
      return true;
    }());

    return fullString ?? 'ChatCard';
  }
}
