// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class AgentChange {
  const AgentChange();

  void serialize(BinarySerializer serializer);

  static AgentChange deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return AgentChangeWorkingWeight.load(deserializer);
      case 1: return AgentChangeMax.load(deserializer);
      case 2: return AgentChangeSkipDay.load(deserializer);
      case 3: return AgentChangeCorrection.load(deserializer);
      case 4: return AgentChangeNewWorkout.load(deserializer);
      case 5: return AgentChangeDeleteWorkout.load(deserializer);
      case 6: return AgentChangePreference.load(deserializer);
      case 7: return AgentChangeNewProgram.load(deserializer);
      case 8: return AgentChangeProgramChange.load(deserializer);
      case 9: return AgentChangeDeleteProgram.load(deserializer);
      case 10: return AgentChangeNewExercise.load(deserializer);
      case 11: return AgentChangeExerciseChange.load(deserializer);
      case 12: return AgentChangeDeleteExercise.load(deserializer);
      case 13: return AgentChangeNewPalette.load(deserializer);
      case 14: return AgentChangePaletteChange.load(deserializer);
      case 15: return AgentChangeDeletePalette.load(deserializer);
      case 16: return AgentChangeNewMeasurement.load(deserializer);
      case 17: return AgentChangeMeasurementChange.load(deserializer);
      case 18: return AgentChangeDeleteMeasurement.load(deserializer);
      default: throw Exception('Unknown variant index for AgentChange: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static AgentChange bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentChange.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class AgentChangeWorkingWeight extends AgentChange {
  const AgentChangeWorkingWeight(
  ) : super();

  static AgentChangeWorkingWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeWorkingWeight(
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

    return other is AgentChangeWorkingWeight;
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

    return fullString ?? 'AgentChangeWorkingWeight';
  }
}

@immutable
class AgentChangeMax extends AgentChange {
  const AgentChangeMax(
  ) : super();

  static AgentChangeMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeMax(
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

    return other is AgentChangeMax;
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

    return fullString ?? 'AgentChangeMax';
  }
}

@immutable
class AgentChangeSkipDay extends AgentChange {
  const AgentChangeSkipDay(
  ) : super();

  static AgentChangeSkipDay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeSkipDay(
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

    return other is AgentChangeSkipDay;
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

    return fullString ?? 'AgentChangeSkipDay';
  }
}

@immutable
class AgentChangeCorrection extends AgentChange {
  const AgentChangeCorrection(
  ) : super();

  static AgentChangeCorrection load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeCorrection(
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

    return other is AgentChangeCorrection;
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

    return fullString ?? 'AgentChangeCorrection';
  }
}

@immutable
class AgentChangeNewWorkout extends AgentChange {
  const AgentChangeNewWorkout(
  ) : super();

  static AgentChangeNewWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeNewWorkout(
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

    return other is AgentChangeNewWorkout;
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

    return fullString ?? 'AgentChangeNewWorkout';
  }
}

@immutable
class AgentChangeDeleteWorkout extends AgentChange {
  const AgentChangeDeleteWorkout(
  ) : super();

  static AgentChangeDeleteWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeDeleteWorkout(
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

    return other is AgentChangeDeleteWorkout;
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

    return fullString ?? 'AgentChangeDeleteWorkout';
  }
}

@immutable
class AgentChangePreference extends AgentChange {
  const AgentChangePreference(
  ) : super();

  static AgentChangePreference load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangePreference(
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

    return other is AgentChangePreference;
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

    return fullString ?? 'AgentChangePreference';
  }
}

@immutable
class AgentChangeNewProgram extends AgentChange {
  const AgentChangeNewProgram(
  ) : super();

  static AgentChangeNewProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeNewProgram(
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

    return other is AgentChangeNewProgram;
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

    return fullString ?? 'AgentChangeNewProgram';
  }
}

@immutable
class AgentChangeProgramChange extends AgentChange {
  const AgentChangeProgramChange(
  ) : super();

  static AgentChangeProgramChange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeProgramChange(
    );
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

    return other is AgentChangeProgramChange;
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

    return fullString ?? 'AgentChangeProgramChange';
  }
}

@immutable
class AgentChangeDeleteProgram extends AgentChange {
  const AgentChangeDeleteProgram(
  ) : super();

  static AgentChangeDeleteProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeDeleteProgram(
    );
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

    return other is AgentChangeDeleteProgram;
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

    return fullString ?? 'AgentChangeDeleteProgram';
  }
}

@immutable
class AgentChangeNewExercise extends AgentChange {
  const AgentChangeNewExercise(
  ) : super();

  static AgentChangeNewExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeNewExercise(
    );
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

    return other is AgentChangeNewExercise;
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

    return fullString ?? 'AgentChangeNewExercise';
  }
}

@immutable
class AgentChangeExerciseChange extends AgentChange {
  const AgentChangeExerciseChange(
  ) : super();

  static AgentChangeExerciseChange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeExerciseChange(
    );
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

    return other is AgentChangeExerciseChange;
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

    return fullString ?? 'AgentChangeExerciseChange';
  }
}

@immutable
class AgentChangeDeleteExercise extends AgentChange {
  const AgentChangeDeleteExercise(
  ) : super();

  static AgentChangeDeleteExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeDeleteExercise(
    );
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

    return other is AgentChangeDeleteExercise;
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

    return fullString ?? 'AgentChangeDeleteExercise';
  }
}

@immutable
class AgentChangeNewPalette extends AgentChange {
  const AgentChangeNewPalette(
  ) : super();

  static AgentChangeNewPalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeNewPalette(
    );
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

    return other is AgentChangeNewPalette;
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

    return fullString ?? 'AgentChangeNewPalette';
  }
}

@immutable
class AgentChangePaletteChange extends AgentChange {
  const AgentChangePaletteChange(
  ) : super();

  static AgentChangePaletteChange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangePaletteChange(
    );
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

    return other is AgentChangePaletteChange;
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

    return fullString ?? 'AgentChangePaletteChange';
  }
}

@immutable
class AgentChangeDeletePalette extends AgentChange {
  const AgentChangeDeletePalette(
  ) : super();

  static AgentChangeDeletePalette load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeDeletePalette(
    );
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

    return other is AgentChangeDeletePalette;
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

    return fullString ?? 'AgentChangeDeletePalette';
  }
}

@immutable
class AgentChangeNewMeasurement extends AgentChange {
  const AgentChangeNewMeasurement(
  ) : super();

  static AgentChangeNewMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeNewMeasurement(
    );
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

    return other is AgentChangeNewMeasurement;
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

    return fullString ?? 'AgentChangeNewMeasurement';
  }
}

@immutable
class AgentChangeMeasurementChange extends AgentChange {
  const AgentChangeMeasurementChange(
  ) : super();

  static AgentChangeMeasurementChange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeMeasurementChange(
    );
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

    return other is AgentChangeMeasurementChange;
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

    return fullString ?? 'AgentChangeMeasurementChange';
  }
}

@immutable
class AgentChangeDeleteMeasurement extends AgentChange {
  const AgentChangeDeleteMeasurement(
  ) : super();

  static AgentChangeDeleteMeasurement load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentChangeDeleteMeasurement(
    );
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

    return other is AgentChangeDeleteMeasurement;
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

    return fullString ?? 'AgentChangeDeleteMeasurement';
  }
}
