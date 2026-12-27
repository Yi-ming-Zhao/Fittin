// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Muscle {
  const Muscle();

  void serialize(BinarySerializer serializer);

  static Muscle deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return MuscleChest.load(deserializer);
      case 1:
        return MuscleAnteriorDeltoids.load(deserializer);
      case 2:
        return MuscleLateralDeltoids.load(deserializer);
      case 3:
        return MuscleRearDeltoids.load(deserializer);
      case 4:
        return MuscleTriceps.load(deserializer);
      case 5:
        return MuscleBiceps.load(deserializer);
      case 6:
        return MuscleForearms.load(deserializer);
      case 7:
        return MuscleLats.load(deserializer);
      case 8:
        return MuscleUpperBack.load(deserializer);
      case 9:
        return MuscleLowerBack.load(deserializer);
      case 10:
        return MuscleCore.load(deserializer);
      case 11:
        return MuscleGlutes.load(deserializer);
      case 12:
        return MuscleQuadriceps.load(deserializer);
      case 13:
        return MuscleHamstrings.load(deserializer);
      case 14:
        return MuscleCalves.load(deserializer);
      case 15:
        return MuscleAdductors.load(deserializer);
      case 16:
        return MuscleRotatorCuff.load(deserializer);
      case 17:
        return MuscleHipFlexors.load(deserializer);
      case 18:
        return MuscleTibialisAnterior.load(deserializer);
      default:
        throw Exception('Unknown variant index for Muscle: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Muscle bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Muscle.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class MuscleChest extends Muscle {
  const MuscleChest() : super();

  static MuscleChest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleChest();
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

    return other is MuscleChest;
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

    return fullString ?? 'MuscleChest';
  }
}

@immutable
class MuscleAnteriorDeltoids extends Muscle {
  const MuscleAnteriorDeltoids() : super();

  static MuscleAnteriorDeltoids load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleAnteriorDeltoids();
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

    return other is MuscleAnteriorDeltoids;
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

    return fullString ?? 'MuscleAnteriorDeltoids';
  }
}

@immutable
class MuscleLateralDeltoids extends Muscle {
  const MuscleLateralDeltoids() : super();

  static MuscleLateralDeltoids load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleLateralDeltoids();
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

    return other is MuscleLateralDeltoids;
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

    return fullString ?? 'MuscleLateralDeltoids';
  }
}

@immutable
class MuscleRearDeltoids extends Muscle {
  const MuscleRearDeltoids() : super();

  static MuscleRearDeltoids load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleRearDeltoids();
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

    return other is MuscleRearDeltoids;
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

    return fullString ?? 'MuscleRearDeltoids';
  }
}

@immutable
class MuscleTriceps extends Muscle {
  const MuscleTriceps() : super();

  static MuscleTriceps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleTriceps();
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

    return other is MuscleTriceps;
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

    return fullString ?? 'MuscleTriceps';
  }
}

@immutable
class MuscleBiceps extends Muscle {
  const MuscleBiceps() : super();

  static MuscleBiceps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleBiceps();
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

    return other is MuscleBiceps;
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

    return fullString ?? 'MuscleBiceps';
  }
}

@immutable
class MuscleForearms extends Muscle {
  const MuscleForearms() : super();

  static MuscleForearms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleForearms();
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

    return other is MuscleForearms;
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

    return fullString ?? 'MuscleForearms';
  }
}

@immutable
class MuscleLats extends Muscle {
  const MuscleLats() : super();

  static MuscleLats load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleLats();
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

    return other is MuscleLats;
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

    return fullString ?? 'MuscleLats';
  }
}

@immutable
class MuscleUpperBack extends Muscle {
  const MuscleUpperBack() : super();

  static MuscleUpperBack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleUpperBack();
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

    return other is MuscleUpperBack;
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

    return fullString ?? 'MuscleUpperBack';
  }
}

@immutable
class MuscleLowerBack extends Muscle {
  const MuscleLowerBack() : super();

  static MuscleLowerBack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleLowerBack();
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

    return other is MuscleLowerBack;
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

    return fullString ?? 'MuscleLowerBack';
  }
}

@immutable
class MuscleCore extends Muscle {
  const MuscleCore() : super();

  static MuscleCore load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleCore();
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

    return other is MuscleCore;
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

    return fullString ?? 'MuscleCore';
  }
}

@immutable
class MuscleGlutes extends Muscle {
  const MuscleGlutes() : super();

  static MuscleGlutes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleGlutes();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleGlutes;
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

    return fullString ?? 'MuscleGlutes';
  }
}

@immutable
class MuscleQuadriceps extends Muscle {
  const MuscleQuadriceps() : super();

  static MuscleQuadriceps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleQuadriceps();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleQuadriceps;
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

    return fullString ?? 'MuscleQuadriceps';
  }
}

@immutable
class MuscleHamstrings extends Muscle {
  const MuscleHamstrings() : super();

  static MuscleHamstrings load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleHamstrings();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleHamstrings;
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

    return fullString ?? 'MuscleHamstrings';
  }
}

@immutable
class MuscleCalves extends Muscle {
  const MuscleCalves() : super();

  static MuscleCalves load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleCalves();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleCalves;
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

    return fullString ?? 'MuscleCalves';
  }
}

@immutable
class MuscleAdductors extends Muscle {
  const MuscleAdductors() : super();

  static MuscleAdductors load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleAdductors();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleAdductors;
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

    return fullString ?? 'MuscleAdductors';
  }
}

@immutable
class MuscleRotatorCuff extends Muscle {
  const MuscleRotatorCuff() : super();

  static MuscleRotatorCuff load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleRotatorCuff();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleRotatorCuff;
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

    return fullString ?? 'MuscleRotatorCuff';
  }
}

@immutable
class MuscleHipFlexors extends Muscle {
  const MuscleHipFlexors() : super();

  static MuscleHipFlexors load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleHipFlexors();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(17);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleHipFlexors;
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

    return fullString ?? 'MuscleHipFlexors';
  }
}

@immutable
class MuscleTibialisAnterior extends Muscle {
  const MuscleTibialisAnterior() : super();

  static MuscleTibialisAnterior load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MuscleTibialisAnterior();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MuscleTibialisAnterior;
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

    return fullString ?? 'MuscleTibialisAnterior';
  }
}
