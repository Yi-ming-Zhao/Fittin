// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class QrCode {
  const QrCode({
    required this.size,
    required this.dark,
  });

  static QrCode deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = QrCode(
      size: deserializer.deserializeUint32(),
      dark: TraitHelpers.deserializeVectorBool(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static QrCode bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = QrCode.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int size;
  final List<bool> dark;

  QrCode copyWith({
    int? size,
    List<bool>? dark,
  }) {
    return QrCode(
      size: size ?? this.size,
      dark: dark ?? this.dark,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(size);
    TraitHelpers.serializeVectorBool(dark, serializer);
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

    return other is QrCode
      && size == other.size
      && listEquals(dark, other.dark);
  }

  @override
  int get hashCode => Object.hash(
        size,
        dark,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'size: $size, '
        'dark: $dark'
        ')';
      return true;
    }());

    return fullString ?? 'QrCode';
  }
}
