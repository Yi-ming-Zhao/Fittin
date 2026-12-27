// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ChatSpan {
  const ChatSpan({
    required this.text,
    required this.bold,
    required this.italic,
    required this.struck,
    required this.code,
    this.link,
  });

  static ChatSpan deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChatSpan(
      text: deserializer.deserializeString(),
      bold: deserializer.deserializeBool(),
      italic: deserializer.deserializeBool(),
      struck: deserializer.deserializeBool(),
      code: deserializer.deserializeBool(),
      link: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ChatSpan bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChatSpan.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String text;
  final bool bold;
  final bool italic;
  final bool struck;
  final bool code;
  final String? link;

  ChatSpan copyWith({
    String? text,
    bool? bold,
    bool? italic,
    bool? struck,
    bool? code,
    String? Function()? link,
  }) {
    return ChatSpan(
      text: text ?? this.text,
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      struck: struck ?? this.struck,
      code: code ?? this.code,
      link: link == null ? this.link : link(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(text);
    serializer.serializeBool(bold);
    serializer.serializeBool(italic);
    serializer.serializeBool(struck);
    serializer.serializeBool(code);
    TraitHelpers.serializeOptionStr(link, serializer);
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

    return other is ChatSpan
      && text == other.text
      && bold == other.bold
      && italic == other.italic
      && struck == other.struck
      && code == other.code
      && link == other.link;
  }

  @override
  int get hashCode => Object.hash(
        text,
        bold,
        italic,
        struck,
        code,
        link,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text, '
        'bold: $bold, '
        'italic: $italic, '
        'struck: $struck, '
        'code: $code, '
        'link: $link'
        ')';
      return true;
    }());

    return fullString ?? 'ChatSpan';
  }
}
