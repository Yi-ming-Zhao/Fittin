// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class PalettePart {
  const PalettePart();

  void serialize(BinarySerializer serializer);

  static PalettePart deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return PalettePartBackground.load(deserializer);
      case 1:
        return PalettePartSurface.load(deserializer);
      case 2:
        return PalettePartForeground.load(deserializer);
      case 3:
        return PalettePartMutedForeground.load(deserializer);
      case 4:
        return PalettePartAccent.load(deserializer);
      case 5:
        return PalettePartAccentInk.load(deserializer);
      case 6:
        return PalettePartStrength.load(deserializer);
      case 7:
        return PalettePartCardio.load(deserializer);
      case 8:
        return PalettePartSuccess.load(deserializer);
      case 9:
        return PalettePartWarning.load(deserializer);
      case 10:
        return PalettePartDanger.load(deserializer);
      default:
        throw Exception('Unknown variant index for PalettePart: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static PalettePart bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PalettePart.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class PalettePartBackground extends PalettePart {
  const PalettePartBackground() : super();

  static PalettePartBackground load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartBackground();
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

    return other is PalettePartBackground;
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

    return fullString ?? 'PalettePartBackground';
  }
}

@immutable
class PalettePartSurface extends PalettePart {
  const PalettePartSurface() : super();

  static PalettePartSurface load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartSurface();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartSurface;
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

    return fullString ?? 'PalettePartSurface';
  }
}

@immutable
class PalettePartForeground extends PalettePart {
  const PalettePartForeground() : super();

  static PalettePartForeground load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartForeground();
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

    return other is PalettePartForeground;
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

    return fullString ?? 'PalettePartForeground';
  }
}

@immutable
class PalettePartMutedForeground extends PalettePart {
  const PalettePartMutedForeground() : super();

  static PalettePartMutedForeground load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartMutedForeground();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartMutedForeground;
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

    return fullString ?? 'PalettePartMutedForeground';
  }
}

@immutable
class PalettePartAccent extends PalettePart {
  const PalettePartAccent() : super();

  static PalettePartAccent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartAccent();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartAccent;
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

    return fullString ?? 'PalettePartAccent';
  }
}

@immutable
class PalettePartAccentInk extends PalettePart {
  const PalettePartAccentInk() : super();

  static PalettePartAccentInk load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartAccentInk();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartAccentInk;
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

    return fullString ?? 'PalettePartAccentInk';
  }
}

@immutable
class PalettePartStrength extends PalettePart {
  const PalettePartStrength() : super();

  static PalettePartStrength load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartStrength();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartStrength;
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

    return fullString ?? 'PalettePartStrength';
  }
}

@immutable
class PalettePartCardio extends PalettePart {
  const PalettePartCardio() : super();

  static PalettePartCardio load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartCardio();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartCardio;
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

    return fullString ?? 'PalettePartCardio';
  }
}

@immutable
class PalettePartSuccess extends PalettePart {
  const PalettePartSuccess() : super();

  static PalettePartSuccess load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartSuccess();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartSuccess;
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

    return fullString ?? 'PalettePartSuccess';
  }
}

@immutable
class PalettePartWarning extends PalettePart {
  const PalettePartWarning() : super();

  static PalettePartWarning load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartWarning();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartWarning;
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

    return fullString ?? 'PalettePartWarning';
  }
}

@immutable
class PalettePartDanger extends PalettePart {
  const PalettePartDanger() : super();

  static PalettePartDanger load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PalettePartDanger();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PalettePartDanger;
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

    return fullString ?? 'PalettePartDanger';
  }
}
