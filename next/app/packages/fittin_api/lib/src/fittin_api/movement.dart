// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Movement {
  const Movement();

  void serialize(BinarySerializer serializer);

  static Movement deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return MovementSquat.load(deserializer);
      case 1:
        return MovementHinge.load(deserializer);
      case 2:
        return MovementHorizontalPress.load(deserializer);
      case 3:
        return MovementVerticalPress.load(deserializer);
      case 4:
        return MovementHorizontalPull.load(deserializer);
      case 5:
        return MovementVerticalPull.load(deserializer);
      case 6:
        return MovementKneeDominant.load(deserializer);
      case 7:
        return MovementHipExtension.load(deserializer);
      case 8:
        return MovementElbowFlexion.load(deserializer);
      case 9:
        return MovementElbowExtension.load(deserializer);
      case 10:
        return MovementShoulderAbduction.load(deserializer);
      case 11:
        return MovementShoulderExternalRotation.load(deserializer);
      case 12:
        return MovementLocomotion.load(deserializer);
      case 13:
        return MovementCore.load(deserializer);
      case 14:
        return MovementKneeFlexion.load(deserializer);
      case 15:
        return MovementHipAbduction.load(deserializer);
      case 16:
        return MovementHipAdduction.load(deserializer);
      case 17:
        return MovementHipFlexion.load(deserializer);
      case 18:
        return MovementAnklePlantarFlexion.load(deserializer);
      case 19:
        return MovementAnkleDorsiflexion.load(deserializer);
      case 20:
        return MovementWristFlexion.load(deserializer);
      case 21:
        return MovementWristExtension.load(deserializer);
      case 22:
        return MovementShoulderFlexion.load(deserializer);
      case 23:
        return MovementHorizontalAdduction.load(deserializer);
      case 24:
        return MovementScapularElevation.load(deserializer);
      case 25:
        return MovementOlympicLift.load(deserializer);
      default:
        throw Exception('Unknown variant index for Movement: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Movement bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Movement.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class MovementSquat extends Movement {
  const MovementSquat() : super();

  static MovementSquat load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementSquat();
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

    return other is MovementSquat;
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

    return fullString ?? 'MovementSquat';
  }
}

@immutable
class MovementHinge extends Movement {
  const MovementHinge() : super();

  static MovementHinge load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHinge();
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

    return other is MovementHinge;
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

    return fullString ?? 'MovementHinge';
  }
}

@immutable
class MovementHorizontalPress extends Movement {
  const MovementHorizontalPress() : super();

  static MovementHorizontalPress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHorizontalPress();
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

    return other is MovementHorizontalPress;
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

    return fullString ?? 'MovementHorizontalPress';
  }
}

@immutable
class MovementVerticalPress extends Movement {
  const MovementVerticalPress() : super();

  static MovementVerticalPress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementVerticalPress();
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

    return other is MovementVerticalPress;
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

    return fullString ?? 'MovementVerticalPress';
  }
}

@immutable
class MovementHorizontalPull extends Movement {
  const MovementHorizontalPull() : super();

  static MovementHorizontalPull load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHorizontalPull();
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

    return other is MovementHorizontalPull;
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

    return fullString ?? 'MovementHorizontalPull';
  }
}

@immutable
class MovementVerticalPull extends Movement {
  const MovementVerticalPull() : super();

  static MovementVerticalPull load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementVerticalPull();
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

    return other is MovementVerticalPull;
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

    return fullString ?? 'MovementVerticalPull';
  }
}

@immutable
class MovementKneeDominant extends Movement {
  const MovementKneeDominant() : super();

  static MovementKneeDominant load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementKneeDominant();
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

    return other is MovementKneeDominant;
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

    return fullString ?? 'MovementKneeDominant';
  }
}

@immutable
class MovementHipExtension extends Movement {
  const MovementHipExtension() : super();

  static MovementHipExtension load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHipExtension();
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

    return other is MovementHipExtension;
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

    return fullString ?? 'MovementHipExtension';
  }
}

@immutable
class MovementElbowFlexion extends Movement {
  const MovementElbowFlexion() : super();

  static MovementElbowFlexion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementElbowFlexion();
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

    return other is MovementElbowFlexion;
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

    return fullString ?? 'MovementElbowFlexion';
  }
}

@immutable
class MovementElbowExtension extends Movement {
  const MovementElbowExtension() : super();

  static MovementElbowExtension load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementElbowExtension();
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

    return other is MovementElbowExtension;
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

    return fullString ?? 'MovementElbowExtension';
  }
}

@immutable
class MovementShoulderAbduction extends Movement {
  const MovementShoulderAbduction() : super();

  static MovementShoulderAbduction load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementShoulderAbduction();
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

    return other is MovementShoulderAbduction;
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

    return fullString ?? 'MovementShoulderAbduction';
  }
}

@immutable
class MovementShoulderExternalRotation extends Movement {
  const MovementShoulderExternalRotation() : super();

  static MovementShoulderExternalRotation load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementShoulderExternalRotation();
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

    return other is MovementShoulderExternalRotation;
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

    return fullString ?? 'MovementShoulderExternalRotation';
  }
}

@immutable
class MovementLocomotion extends Movement {
  const MovementLocomotion() : super();

  static MovementLocomotion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementLocomotion();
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

    return other is MovementLocomotion;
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

    return fullString ?? 'MovementLocomotion';
  }
}

@immutable
class MovementCore extends Movement {
  const MovementCore() : super();

  static MovementCore load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementCore();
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

    return other is MovementCore;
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

    return fullString ?? 'MovementCore';
  }
}

@immutable
class MovementKneeFlexion extends Movement {
  const MovementKneeFlexion() : super();

  static MovementKneeFlexion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementKneeFlexion();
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

    return other is MovementKneeFlexion;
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

    return fullString ?? 'MovementKneeFlexion';
  }
}

@immutable
class MovementHipAbduction extends Movement {
  const MovementHipAbduction() : super();

  static MovementHipAbduction load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHipAbduction();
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

    return other is MovementHipAbduction;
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

    return fullString ?? 'MovementHipAbduction';
  }
}

@immutable
class MovementHipAdduction extends Movement {
  const MovementHipAdduction() : super();

  static MovementHipAdduction load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHipAdduction();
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

    return other is MovementHipAdduction;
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

    return fullString ?? 'MovementHipAdduction';
  }
}

@immutable
class MovementHipFlexion extends Movement {
  const MovementHipFlexion() : super();

  static MovementHipFlexion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHipFlexion();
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

    return other is MovementHipFlexion;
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

    return fullString ?? 'MovementHipFlexion';
  }
}

@immutable
class MovementAnklePlantarFlexion extends Movement {
  const MovementAnklePlantarFlexion() : super();

  static MovementAnklePlantarFlexion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementAnklePlantarFlexion();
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

    return other is MovementAnklePlantarFlexion;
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

    return fullString ?? 'MovementAnklePlantarFlexion';
  }
}

@immutable
class MovementAnkleDorsiflexion extends Movement {
  const MovementAnkleDorsiflexion() : super();

  static MovementAnkleDorsiflexion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementAnkleDorsiflexion();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MovementAnkleDorsiflexion;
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

    return fullString ?? 'MovementAnkleDorsiflexion';
  }
}

@immutable
class MovementWristFlexion extends Movement {
  const MovementWristFlexion() : super();

  static MovementWristFlexion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementWristFlexion();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MovementWristFlexion;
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

    return fullString ?? 'MovementWristFlexion';
  }
}

@immutable
class MovementWristExtension extends Movement {
  const MovementWristExtension() : super();

  static MovementWristExtension load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementWristExtension();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MovementWristExtension;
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

    return fullString ?? 'MovementWristExtension';
  }
}

@immutable
class MovementShoulderFlexion extends Movement {
  const MovementShoulderFlexion() : super();

  static MovementShoulderFlexion load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementShoulderFlexion();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(22);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MovementShoulderFlexion;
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

    return fullString ?? 'MovementShoulderFlexion';
  }
}

@immutable
class MovementHorizontalAdduction extends Movement {
  const MovementHorizontalAdduction() : super();

  static MovementHorizontalAdduction load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementHorizontalAdduction();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(23);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MovementHorizontalAdduction;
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

    return fullString ?? 'MovementHorizontalAdduction';
  }
}

@immutable
class MovementScapularElevation extends Movement {
  const MovementScapularElevation() : super();

  static MovementScapularElevation load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementScapularElevation();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(24);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MovementScapularElevation;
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

    return fullString ?? 'MovementScapularElevation';
  }
}

@immutable
class MovementOlympicLift extends Movement {
  const MovementOlympicLift() : super();

  static MovementOlympicLift load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovementOlympicLift();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(25);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is MovementOlympicLift;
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

    return fullString ?? 'MovementOlympicLift';
  }
}
