// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ExerciseProblem {
  const ExerciseProblem();

  void serialize(BinarySerializer serializer);

  static ExerciseProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ExerciseProblemNoName.load(deserializer);
      case 1:
        return ExerciseProblemName.load(deserializer);
      case 2:
        return ExerciseProblemStep.load(deserializer);
      case 3:
        return ExerciseProblemNoMuscle.load(deserializer);
      case 4:
        return ExerciseProblemMuscleTwice.load(deserializer);
      case 5:
        return ExerciseProblemTechniques.load(deserializer);
      case 6:
        return ExerciseProblemTags.load(deserializer);
      default:
        throw Exception('Unknown variant index for ExerciseProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static ExerciseProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ExerciseProblemNoName extends ExerciseProblem {
  const ExerciseProblemNoName() : super();

  static ExerciseProblemNoName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProblemNoName();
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

    return other is ExerciseProblemNoName;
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

    return fullString ?? 'ExerciseProblemNoName';
  }
}

@immutable
class ExerciseProblemName extends ExerciseProblem {
  const ExerciseProblemName() : super();

  static ExerciseProblemName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProblemName();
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

    return other is ExerciseProblemName;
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

    return fullString ?? 'ExerciseProblemName';
  }
}

@immutable
class ExerciseProblemStep extends ExerciseProblem {
  const ExerciseProblemStep() : super();

  static ExerciseProblemStep load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProblemStep();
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

    return other is ExerciseProblemStep;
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

    return fullString ?? 'ExerciseProblemStep';
  }
}

@immutable
class ExerciseProblemNoMuscle extends ExerciseProblem {
  const ExerciseProblemNoMuscle() : super();

  static ExerciseProblemNoMuscle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProblemNoMuscle();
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

    return other is ExerciseProblemNoMuscle;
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

    return fullString ?? 'ExerciseProblemNoMuscle';
  }
}

@immutable
class ExerciseProblemMuscleTwice extends ExerciseProblem {
  const ExerciseProblemMuscleTwice() : super();

  static ExerciseProblemMuscleTwice load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProblemMuscleTwice();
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

    return other is ExerciseProblemMuscleTwice;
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

    return fullString ?? 'ExerciseProblemMuscleTwice';
  }
}

@immutable
class ExerciseProblemTechniques extends ExerciseProblem {
  const ExerciseProblemTechniques() : super();

  static ExerciseProblemTechniques load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProblemTechniques();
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

    return other is ExerciseProblemTechniques;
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

    return fullString ?? 'ExerciseProblemTechniques';
  }
}

@immutable
class ExerciseProblemTags extends ExerciseProblem {
  const ExerciseProblemTags() : super();

  static ExerciseProblemTags load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseProblemTags();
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

    return other is ExerciseProblemTags;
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

    return fullString ?? 'ExerciseProblemTags';
  }
}
