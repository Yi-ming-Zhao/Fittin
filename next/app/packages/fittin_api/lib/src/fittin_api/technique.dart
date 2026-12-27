// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Technique {
  const Technique();

  void serialize(BinarySerializer serializer);

  static Technique deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return TechniquePaused.load(deserializer);
      case 1:
        return TechniqueTempo.load(deserializer);
      case 2:
        return TechniqueDropSet.load(deserializer);
      case 3:
        return TechniqueTwentyOne.load(deserializer);
      case 4:
        return TechniqueAssisted.load(deserializer);
      case 5:
        return TechniqueExplosive.load(deserializer);
      case 6:
        return TechniqueIsometric.load(deserializer);
      case 7:
        return TechniquePartial.load(deserializer);
      case 8:
        return TechniqueDeficit.load(deserializer);
      case 9:
        return TechniqueElevated.load(deserializer);
      case 10:
        return TechniqueConstantTension.load(deserializer);
      default:
        throw Exception('Unknown variant index for Technique: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Technique bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Technique.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class TechniquePaused extends Technique {
  const TechniquePaused() : super();

  static TechniquePaused load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniquePaused();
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

    return other is TechniquePaused;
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

    return fullString ?? 'TechniquePaused';
  }
}

@immutable
class TechniqueTempo extends Technique {
  const TechniqueTempo() : super();

  static TechniqueTempo load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueTempo();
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

    return other is TechniqueTempo;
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

    return fullString ?? 'TechniqueTempo';
  }
}

@immutable
class TechniqueDropSet extends Technique {
  const TechniqueDropSet() : super();

  static TechniqueDropSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueDropSet();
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

    return other is TechniqueDropSet;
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

    return fullString ?? 'TechniqueDropSet';
  }
}

@immutable
class TechniqueTwentyOne extends Technique {
  const TechniqueTwentyOne() : super();

  static TechniqueTwentyOne load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueTwentyOne();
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

    return other is TechniqueTwentyOne;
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

    return fullString ?? 'TechniqueTwentyOne';
  }
}

@immutable
class TechniqueAssisted extends Technique {
  const TechniqueAssisted() : super();

  static TechniqueAssisted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueAssisted();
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

    return other is TechniqueAssisted;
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

    return fullString ?? 'TechniqueAssisted';
  }
}

@immutable
class TechniqueExplosive extends Technique {
  const TechniqueExplosive() : super();

  static TechniqueExplosive load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueExplosive();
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

    return other is TechniqueExplosive;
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

    return fullString ?? 'TechniqueExplosive';
  }
}

@immutable
class TechniqueIsometric extends Technique {
  const TechniqueIsometric() : super();

  static TechniqueIsometric load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueIsometric();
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

    return other is TechniqueIsometric;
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

    return fullString ?? 'TechniqueIsometric';
  }
}

@immutable
class TechniquePartial extends Technique {
  const TechniquePartial() : super();

  static TechniquePartial load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniquePartial();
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

    return other is TechniquePartial;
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

    return fullString ?? 'TechniquePartial';
  }
}

@immutable
class TechniqueDeficit extends Technique {
  const TechniqueDeficit() : super();

  static TechniqueDeficit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueDeficit();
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

    return other is TechniqueDeficit;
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

    return fullString ?? 'TechniqueDeficit';
  }
}

@immutable
class TechniqueElevated extends Technique {
  const TechniqueElevated() : super();

  static TechniqueElevated load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueElevated();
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

    return other is TechniqueElevated;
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

    return fullString ?? 'TechniqueElevated';
  }
}

@immutable
class TechniqueConstantTension extends Technique {
  const TechniqueConstantTension() : super();

  static TechniqueConstantTension load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TechniqueConstantTension();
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

    return other is TechniqueConstantTension;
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

    return fullString ?? 'TechniqueConstantTension';
  }
}
