// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TextBlock {
  const TextBlock({
    required this.kind,
    required this.quoted,
    required this.spans,
  });

  static TextBlock deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextBlock(
      kind: TextKind.deserialize(deserializer),
      quoted: deserializer.deserializeBool(),
      spans: TraitHelpers.deserializeVectorChatSpan(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TextBlock bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TextBlock.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final TextKind kind;
  final bool quoted;
  final List<ChatSpan> spans;

  TextBlock copyWith({
    TextKind? kind,
    bool? quoted,
    List<ChatSpan>? spans,
  }) {
    return TextBlock(
      kind: kind ?? this.kind,
      quoted: quoted ?? this.quoted,
      spans: spans ?? this.spans,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    kind.serialize(serializer);
    serializer.serializeBool(quoted);
    TraitHelpers.serializeVectorChatSpan(spans, serializer);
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

    return other is TextBlock
      && kind == other.kind
      && quoted == other.quoted
      && listEquals(spans, other.spans);
  }

  @override
  int get hashCode => Object.hash(
        kind,
        quoted,
        spans,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'kind: $kind, '
        'quoted: $quoted, '
        'spans: $spans'
        ')';
      return true;
    }());

    return fullString ?? 'TextBlock';
  }
}
