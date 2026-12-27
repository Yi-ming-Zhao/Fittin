// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramCode {
  const ProgramCode({
    required this.text,
    required this.qr,
    required this.fitsQr,
  });

  static ProgramCode deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramCode(
      text: deserializer.deserializeString(),
      qr: deserializer.deserializeString(),
      fitsQr: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProgramCode bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramCode.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String text;
  final String qr;
  final bool fitsQr;

  ProgramCode copyWith({
    String? text,
    String? qr,
    bool? fitsQr,
  }) {
    return ProgramCode(
      text: text ?? this.text,
      qr: qr ?? this.qr,
      fitsQr: fitsQr ?? this.fitsQr,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(text);
    serializer.serializeString(qr);
    serializer.serializeBool(fitsQr);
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

    return other is ProgramCode
      && text == other.text
      && qr == other.qr
      && fitsQr == other.fitsQr;
  }

  @override
  int get hashCode => Object.hash(
        text,
        qr,
        fitsQr,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'text: $text, '
        'qr: $qr, '
        'fitsQr: $fitsQr'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramCode';
  }
}
