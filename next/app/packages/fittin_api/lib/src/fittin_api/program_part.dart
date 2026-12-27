// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ProgramPart {
  const ProgramPart();

  void serialize(BinarySerializer serializer);

  static ProgramPart deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ProgramPartBlocks.load(deserializer);
      case 1:
        return ProgramPartWeeks.load(deserializer);
      case 2:
        return ProgramPartDays.load(deserializer);
      case 3:
        return ProgramPartExercises.load(deserializer);
      case 4:
        return ProgramPartGroups.load(deserializer);
      case 5:
        return ProgramPartStages.load(deserializer);
      case 6:
        return ProgramPartConditions.load(deserializer);
      default:
        throw Exception('Unknown variant index for ProgramPart: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static ProgramPart bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramPart.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ProgramPartBlocks extends ProgramPart {
  const ProgramPartBlocks() : super();

  static ProgramPartBlocks load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPartBlocks();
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

    return other is ProgramPartBlocks;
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

    return fullString ?? 'ProgramPartBlocks';
  }
}

@immutable
class ProgramPartWeeks extends ProgramPart {
  const ProgramPartWeeks() : super();

  static ProgramPartWeeks load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPartWeeks();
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

    return other is ProgramPartWeeks;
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

    return fullString ?? 'ProgramPartWeeks';
  }
}

@immutable
class ProgramPartDays extends ProgramPart {
  const ProgramPartDays() : super();

  static ProgramPartDays load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPartDays();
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

    return other is ProgramPartDays;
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

    return fullString ?? 'ProgramPartDays';
  }
}

@immutable
class ProgramPartExercises extends ProgramPart {
  const ProgramPartExercises() : super();

  static ProgramPartExercises load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPartExercises();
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

    return other is ProgramPartExercises;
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

    return fullString ?? 'ProgramPartExercises';
  }
}

@immutable
class ProgramPartGroups extends ProgramPart {
  const ProgramPartGroups() : super();

  static ProgramPartGroups load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPartGroups();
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

    return other is ProgramPartGroups;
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

    return fullString ?? 'ProgramPartGroups';
  }
}

@immutable
class ProgramPartStages extends ProgramPart {
  const ProgramPartStages() : super();

  static ProgramPartStages load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPartStages();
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

    return other is ProgramPartStages;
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

    return fullString ?? 'ProgramPartStages';
  }
}

@immutable
class ProgramPartConditions extends ProgramPart {
  const ProgramPartConditions() : super();

  static ProgramPartConditions load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramPartConditions();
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

    return other is ProgramPartConditions;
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

    return fullString ?? 'ProgramPartConditions';
  }
}
