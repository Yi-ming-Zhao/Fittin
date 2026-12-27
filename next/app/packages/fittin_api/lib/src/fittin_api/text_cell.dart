// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class TextCell {
  const TextCell({
    required this.spans,
  });

  static TextCell deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextCell(
      spans: TraitHelpers.deserializeVectorChatSpan(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static TextCell bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TextCell.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<ChatSpan> spans;

  TextCell copyWith({
    List<ChatSpan>? spans,
  }) {
    return TextCell(
      spans: spans ?? this.spans,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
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

    return other is TextCell
      && listEquals(spans, other.spans);
  }

  @override
  int get hashCode => spans.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'spans: $spans'
        ')';
      return true;
    }());

    return fullString ?? 'TextCell';
  }
}
