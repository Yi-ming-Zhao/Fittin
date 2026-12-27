// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PaletteColor {
  const PaletteColor({
    required this.part,
    required this.color,
  });

  static PaletteColor deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PaletteColor(
      part: PalettePart.deserialize(deserializer),
      color: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PaletteColor bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PaletteColor.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final PalettePart part;
  final String color;

  PaletteColor copyWith({
    PalettePart? part,
    String? color,
  }) {
    return PaletteColor(
      part: part ?? this.part,
      color: color ?? this.color,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    part.serialize(serializer);
    serializer.serializeString(color);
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

    return other is PaletteColor
      && part == other.part
      && color == other.color;
  }

  @override
  int get hashCode => Object.hash(
        part,
        color,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'part: $part, '
        'color: $color'
        ')';
      return true;
    }());

    return fullString ?? 'PaletteColor';
  }
}
