// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramCode {
  const ProgramCode({
    required this.code,
    required this.fitsQr,
  });

  static ProgramCode deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramCode(
      code: deserializer.deserializeString(),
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

  final String code;
  final bool fitsQr;

  ProgramCode copyWith({
    String? code,
    bool? fitsQr,
  }) {
    return ProgramCode(
      code: code ?? this.code,
      fitsQr: fitsQr ?? this.fitsQr,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(code);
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
      && code == other.code
      && fitsQr == other.fitsQr;
  }

  @override
  int get hashCode => Object.hash(
        code,
        fitsQr,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'code: $code, '
        'fitsQr: $fitsQr'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramCode';
  }
}
