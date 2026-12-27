// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Palette {
  const Palette({
    required this.id,
    required this.name,
    required this.base,
    required this.dark,
    required this.colors,
  });

  static Palette deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Palette(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      base: deserializer.deserializeString(),
      dark: deserializer.deserializeBool(),
      colors: TraitHelpers.deserializeVectorPaletteColor(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Palette bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Palette.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final String base;
  final bool dark;
  final List<PaletteColor> colors;

  Palette copyWith({
    String? id,
    String? name,
    String? base,
    bool? dark,
    List<PaletteColor>? colors,
  }) {
    return Palette(
      id: id ?? this.id,
      name: name ?? this.name,
      base: base ?? this.base,
      dark: dark ?? this.dark,
      colors: colors ?? this.colors,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeString(base);
    serializer.serializeBool(dark);
    TraitHelpers.serializeVectorPaletteColor(colors, serializer);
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

    return other is Palette &&
        id == other.id &&
        name == other.name &&
        base == other.base &&
        dark == other.dark &&
        listEquals(colors, other.colors);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        base,
        dark,
        colors,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'name: $name, '
          'base: $base, '
          'dark: $dark, '
          'colors: $colors'
          ')';
      return true;
    }());

    return fullString ?? 'Palette';
  }
}
