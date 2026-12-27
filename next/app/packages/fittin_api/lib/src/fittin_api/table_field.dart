// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TableField {
  const TableField();

  void serialize(BinarySerializer serializer);

  static TableField deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TableFieldDate.load(deserializer);
      case 1: return TableFieldTime.load(deserializer);
      case 2: return TableFieldWorkout.load(deserializer);
      case 3: return TableFieldWorkoutId.load(deserializer);
      case 4: return TableFieldExercise.load(deserializer);
      case 5: return TableFieldExerciseId.load(deserializer);
      case 6: return TableFieldWeight.load(deserializer);
      case 7: return TableFieldUnit.load(deserializer);
      case 8: return TableFieldReps.load(deserializer);
      case 9: return TableFieldSeconds.load(deserializer);
      case 10: return TableFieldSets.load(deserializer);
      case 11: return TableFieldSet.load(deserializer);
      case 12: return TableFieldRpe.load(deserializer);
      case 13: return TableFieldLeft.load(deserializer);
      case 14: return TableFieldNote.load(deserializer);
      case 15: return TableFieldStatus.load(deserializer);
      case 16: return TableFieldRole.load(deserializer);
      case 17: return TableFieldSetup.load(deserializer);
      case 18: return TableFieldRest.load(deserializer);
      default: throw Exception('Unknown variant index for TableField: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static TableField bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TableField.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TableFieldDate extends TableField {
  const TableFieldDate(
  ) : super();

  static TableFieldDate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldDate(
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

    return other is TableFieldDate;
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

    return fullString ?? 'TableFieldDate';
  }
}

@immutable
class TableFieldTime extends TableField {
  const TableFieldTime(
  ) : super();

  static TableFieldTime load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldTime(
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

    return other is TableFieldTime;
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

    return fullString ?? 'TableFieldTime';
  }
}

@immutable
class TableFieldWorkout extends TableField {
  const TableFieldWorkout(
  ) : super();

  static TableFieldWorkout load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldWorkout(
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

    return other is TableFieldWorkout;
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

    return fullString ?? 'TableFieldWorkout';
  }
}

@immutable
class TableFieldWorkoutId extends TableField {
  const TableFieldWorkoutId(
  ) : super();

  static TableFieldWorkoutId load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldWorkoutId(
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

    return other is TableFieldWorkoutId;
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

    return fullString ?? 'TableFieldWorkoutId';
  }
}

@immutable
class TableFieldExercise extends TableField {
  const TableFieldExercise(
  ) : super();

  static TableFieldExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldExercise(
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

    return other is TableFieldExercise;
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

    return fullString ?? 'TableFieldExercise';
  }
}

@immutable
class TableFieldExerciseId extends TableField {
  const TableFieldExerciseId(
  ) : super();

  static TableFieldExerciseId load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldExerciseId(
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

    return other is TableFieldExerciseId;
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

    return fullString ?? 'TableFieldExerciseId';
  }
}

@immutable
class TableFieldWeight extends TableField {
  const TableFieldWeight(
  ) : super();

  static TableFieldWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldWeight(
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

    return other is TableFieldWeight;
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

    return fullString ?? 'TableFieldWeight';
  }
}

@immutable
class TableFieldUnit extends TableField {
  const TableFieldUnit(
  ) : super();

  static TableFieldUnit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldUnit(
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

    return other is TableFieldUnit;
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

    return fullString ?? 'TableFieldUnit';
  }
}

@immutable
class TableFieldReps extends TableField {
  const TableFieldReps(
  ) : super();

  static TableFieldReps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldReps(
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

    return other is TableFieldReps;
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

    return fullString ?? 'TableFieldReps';
  }
}

@immutable
class TableFieldSeconds extends TableField {
  const TableFieldSeconds(
  ) : super();

  static TableFieldSeconds load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldSeconds(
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

    return other is TableFieldSeconds;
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

    return fullString ?? 'TableFieldSeconds';
  }
}

@immutable
class TableFieldSets extends TableField {
  const TableFieldSets(
  ) : super();

  static TableFieldSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldSets(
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

    return other is TableFieldSets;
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

    return fullString ?? 'TableFieldSets';
  }
}

@immutable
class TableFieldSet extends TableField {
  const TableFieldSet(
  ) : super();

  static TableFieldSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldSet(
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

    return other is TableFieldSet;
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

    return fullString ?? 'TableFieldSet';
  }
}

@immutable
class TableFieldRpe extends TableField {
  const TableFieldRpe(
  ) : super();

  static TableFieldRpe load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldRpe(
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

    return other is TableFieldRpe;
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

    return fullString ?? 'TableFieldRpe';
  }
}

@immutable
class TableFieldLeft extends TableField {
  const TableFieldLeft(
  ) : super();

  static TableFieldLeft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldLeft(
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

    return other is TableFieldLeft;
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

    return fullString ?? 'TableFieldLeft';
  }
}

@immutable
class TableFieldNote extends TableField {
  const TableFieldNote(
  ) : super();

  static TableFieldNote load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldNote(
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

    return other is TableFieldNote;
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

    return fullString ?? 'TableFieldNote';
  }
}

@immutable
class TableFieldStatus extends TableField {
  const TableFieldStatus(
  ) : super();

  static TableFieldStatus load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldStatus(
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

    return other is TableFieldStatus;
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

    return fullString ?? 'TableFieldStatus';
  }
}

@immutable
class TableFieldRole extends TableField {
  const TableFieldRole(
  ) : super();

  static TableFieldRole load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldRole(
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

    return other is TableFieldRole;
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

    return fullString ?? 'TableFieldRole';
  }
}

@immutable
class TableFieldSetup extends TableField {
  const TableFieldSetup(
  ) : super();

  static TableFieldSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldSetup(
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

    return other is TableFieldSetup;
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

    return fullString ?? 'TableFieldSetup';
  }
}

@immutable
class TableFieldRest extends TableField {
  const TableFieldRest(
  ) : super();

  static TableFieldRest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TableFieldRest(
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

    return other is TableFieldRest;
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

    return fullString ?? 'TableFieldRest';
  }
}
