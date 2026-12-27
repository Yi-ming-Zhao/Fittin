// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ClipHead {
  const ClipHead({
    required this.file,
    required this.bytes,
    required this.text,
  });

  static ClipHead deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ClipHead(
      file: deserializer.deserializeString(),
      bytes: deserializer.deserializeFloat64(),
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ClipHead bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ClipHead.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String file;
  final double bytes;
  final String text;

  ClipHead copyWith({
    String? file,
    double? bytes,
    String? text,
  }) {
    return ClipHead(
      file: file ?? this.file,
      bytes: bytes ?? this.bytes,
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(file);
    serializer.serializeFloat64(bytes);
    serializer.serializeString(text);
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

    return other is ClipHead
      && file == other.file
      && bytes == other.bytes
      && text == other.text;
  }

  @override
  int get hashCode => Object.hash(
        file,
        bytes,
        text,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'file: $file, '
        'bytes: $bytes, '
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'ClipHead';
  }
}
