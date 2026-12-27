// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class CardioIcon {
  const CardioIcon();

  void serialize(BinarySerializer serializer);

  static CardioIcon deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return CardioIconRun.load(deserializer);
      case 1: return CardioIconIncline.load(deserializer);
      case 2: return CardioIconBike.load(deserializer);
      case 3: return CardioIconRow.load(deserializer);
      case 4: return CardioIconStairs.load(deserializer);
      case 5: return CardioIconSwim.load(deserializer);
      case 6: return CardioIconElliptical.load(deserializer);
      case 7: return CardioIconGeneric.load(deserializer);
      default: throw Exception('Unknown variant index for CardioIcon: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static CardioIcon bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioIcon.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class CardioIconRun extends CardioIcon {
  const CardioIconRun(
  ) : super();

  static CardioIconRun load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconRun(
    );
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

    return other is CardioIconRun;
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

    return fullString ?? 'CardioIconRun';
  }
}

@immutable
class CardioIconIncline extends CardioIcon {
  const CardioIconIncline(
  ) : super();

  static CardioIconIncline load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconIncline(
    );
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

    return other is CardioIconIncline;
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

    return fullString ?? 'CardioIconIncline';
  }
}

@immutable
class CardioIconBike extends CardioIcon {
  const CardioIconBike(
  ) : super();

  static CardioIconBike load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconBike(
    );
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

    return other is CardioIconBike;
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

    return fullString ?? 'CardioIconBike';
  }
}

@immutable
class CardioIconRow extends CardioIcon {
  const CardioIconRow(
  ) : super();

  static CardioIconRow load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconRow(
    );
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

    return other is CardioIconRow;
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

    return fullString ?? 'CardioIconRow';
  }
}

@immutable
class CardioIconStairs extends CardioIcon {
  const CardioIconStairs(
  ) : super();

  static CardioIconStairs load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconStairs(
    );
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

    return other is CardioIconStairs;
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

    return fullString ?? 'CardioIconStairs';
  }
}

@immutable
class CardioIconSwim extends CardioIcon {
  const CardioIconSwim(
  ) : super();

  static CardioIconSwim load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconSwim(
    );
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

    return other is CardioIconSwim;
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

    return fullString ?? 'CardioIconSwim';
  }
}

@immutable
class CardioIconElliptical extends CardioIcon {
  const CardioIconElliptical(
  ) : super();

  static CardioIconElliptical load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconElliptical(
    );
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

    return other is CardioIconElliptical;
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

    return fullString ?? 'CardioIconElliptical';
  }
}

@immutable
class CardioIconGeneric extends CardioIcon {
  const CardioIconGeneric(
  ) : super();

  static CardioIconGeneric load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioIconGeneric(
    );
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

    return other is CardioIconGeneric;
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

    return fullString ?? 'CardioIconGeneric';
  }
}
