// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class PaletteRule {
  const PaletteRule();

  void serialize(BinarySerializer serializer);

  static PaletteRule deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return PaletteRuleName.load(deserializer);
      case 1:
        return PaletteRuleReadable.load(deserializer);
      case 2:
        return PaletteRuleApart.load(deserializer);
      case 3:
        return PaletteRuleHue.load(deserializer);
      default:
        throw Exception('Unknown variant index for PaletteRule: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static PaletteRule bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PaletteRule.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class PaletteRuleName extends PaletteRule {
  const PaletteRuleName() : super();

  static PaletteRuleName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PaletteRuleName();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PaletteRuleName;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'PaletteRuleName';
  }
}

@immutable
class PaletteRuleReadable extends PaletteRule {
  const PaletteRuleReadable({
    required this.text,
    required this.on,
  }) : super();

  static PaletteRuleReadable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PaletteRuleReadable(
      text: PalettePart.deserialize(deserializer),
      on: PalettePart.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PalettePart text;
  final PalettePart on;

  PaletteRuleReadable copyWith({
    PalettePart? text,
    PalettePart? on,
  }) {
    return PaletteRuleReadable(
      text: text ?? this.text,
      on: on ?? this.on,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    text.serialize(serializer);
    on.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PaletteRuleReadable && text == other.text && on == other.on;
  }

  @override
  int get hashCode => Object.hash(
        text,
        on,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'text: $text, '
          'on: $on'
          ')';
      return true;
    }());

    return fullString ?? 'PaletteRuleReadable';
  }
}

@immutable
class PaletteRuleApart extends PaletteRule {
  const PaletteRuleApart() : super();

  static PaletteRuleApart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PaletteRuleApart();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PaletteRuleApart;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'PaletteRuleApart';
  }
}

@immutable
class PaletteRuleHue extends PaletteRule {
  const PaletteRuleHue({
    required this.part,
  }) : super();

  static PaletteRuleHue load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PaletteRuleHue(
      part: PalettePart.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final PalettePart part;

  PaletteRuleHue copyWith({
    PalettePart? part,
  }) {
    return PaletteRuleHue(
      part: part ?? this.part,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    part.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PaletteRuleHue && part == other.part;
  }

  @override
  int get hashCode => part.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'part: $part'
          ')';
      return true;
    }());

    return fullString ?? 'PaletteRuleHue';
  }
}
