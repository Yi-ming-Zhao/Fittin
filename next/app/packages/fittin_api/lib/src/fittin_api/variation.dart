// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Variation {
  const Variation();

  void serialize(BinarySerializer serializer);

  static Variation deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return VariationTrapBar.load(deserializer);
      case 1:
        return VariationSmithMachine.load(deserializer);
      case 2:
        return VariationEzBar.load(deserializer);
      case 3:
        return VariationSafetyBar.load(deserializer);
      case 4:
        return VariationLandmine.load(deserializer);
      case 5:
        return VariationRings.load(deserializer);
      case 6:
        return VariationSuspension.load(deserializer);
      case 7:
        return VariationMedicineBall.load(deserializer);
      case 8:
        return VariationSled.load(deserializer);
      case 9:
        return VariationResistanceBand.load(deserializer);
      default:
        throw Exception('Unknown variant index for Variation: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Variation bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Variation.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class VariationTrapBar extends Variation {
  const VariationTrapBar() : super();

  static VariationTrapBar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationTrapBar();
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

    return other is VariationTrapBar;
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

    return fullString ?? 'VariationTrapBar';
  }
}

@immutable
class VariationSmithMachine extends Variation {
  const VariationSmithMachine() : super();

  static VariationSmithMachine load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationSmithMachine();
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

    return other is VariationSmithMachine;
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

    return fullString ?? 'VariationSmithMachine';
  }
}

@immutable
class VariationEzBar extends Variation {
  const VariationEzBar() : super();

  static VariationEzBar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationEzBar();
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

    return other is VariationEzBar;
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

    return fullString ?? 'VariationEzBar';
  }
}

@immutable
class VariationSafetyBar extends Variation {
  const VariationSafetyBar() : super();

  static VariationSafetyBar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationSafetyBar();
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

    return other is VariationSafetyBar;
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

    return fullString ?? 'VariationSafetyBar';
  }
}

@immutable
class VariationLandmine extends Variation {
  const VariationLandmine() : super();

  static VariationLandmine load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationLandmine();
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

    return other is VariationLandmine;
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

    return fullString ?? 'VariationLandmine';
  }
}

@immutable
class VariationRings extends Variation {
  const VariationRings() : super();

  static VariationRings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationRings();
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

    return other is VariationRings;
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

    return fullString ?? 'VariationRings';
  }
}

@immutable
class VariationSuspension extends Variation {
  const VariationSuspension() : super();

  static VariationSuspension load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationSuspension();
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

    return other is VariationSuspension;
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

    return fullString ?? 'VariationSuspension';
  }
}

@immutable
class VariationMedicineBall extends Variation {
  const VariationMedicineBall() : super();

  static VariationMedicineBall load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationMedicineBall();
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

    return other is VariationMedicineBall;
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

    return fullString ?? 'VariationMedicineBall';
  }
}

@immutable
class VariationSled extends Variation {
  const VariationSled() : super();

  static VariationSled load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationSled();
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

    return other is VariationSled;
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

    return fullString ?? 'VariationSled';
  }
}

@immutable
class VariationResistanceBand extends Variation {
  const VariationResistanceBand() : super();

  static VariationResistanceBand load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VariationResistanceBand();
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

    return other is VariationResistanceBand;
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

    return fullString ?? 'VariationResistanceBand';
  }
}
