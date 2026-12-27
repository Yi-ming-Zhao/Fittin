// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class EditText {
  const EditText({
    required this.text,
    required this.saved,
  });

  static EditText deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EditText(
      text: deserializer.deserializeString(),
      saved: TraitHelpers.deserializeMapStrToStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static EditText bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = EditText.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String text;
  final Map<String, String> saved;

  EditText copyWith({
    String? text,
    Map<String, String>? saved,
  }) {
    return EditText(
      text: text ?? this.text,
      saved: saved ?? this.saved,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(text);
    TraitHelpers.serializeMapStrToStr(saved, serializer);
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

    return other is EditText
      && text == other.text
      && mapEquals(saved, other.saved);
  }

  @override
  int get hashCode => Object.hash(
        text,
        saved,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text, '
        'saved: $saved'
        ')';
      return true;
    }());

    return fullString ?? 'EditText';
  }
}
