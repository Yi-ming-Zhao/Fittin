// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExportFile {
  const ExportFile({
    required this.name,
    required this.text,
  });

  static ExportFile deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExportFile(
      name: deserializer.deserializeString(),
      text: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExportFile bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExportFile.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final String text;

  ExportFile copyWith({
    String? name,
    String? text,
  }) {
    return ExportFile(
      name: name ?? this.name,
      text: text ?? this.text,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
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

    return other is ExportFile
      && name == other.name
      && text == other.text;
  }

  @override
  int get hashCode => Object.hash(
        name,
        text,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'text: $text'
        ')';
      return true;
    }());

    return fullString ?? 'ExportFile';
  }
}
