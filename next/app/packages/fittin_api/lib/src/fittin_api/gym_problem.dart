// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class GymProblem {
  const GymProblem();

  void serialize(BinarySerializer serializer);

  static GymProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return GymProblemName.load(deserializer);
      case 1:
        return GymProblemBarName.load(deserializer);
      case 2:
        return GymProblemPlates.load(deserializer);
      case 3:
        return GymProblemDumbbells.load(deserializer);
      case 4:
        return GymProblemKettlebells.load(deserializer);
      case 5:
        return GymProblemTooMany.load(deserializer);
      default:
        throw Exception('Unknown variant index for GymProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static GymProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = GymProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class GymProblemName extends GymProblem {
  const GymProblemName() : super();

  static GymProblemName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymProblemName();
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

    return other is GymProblemName;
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

    return fullString ?? 'GymProblemName';
  }
}

@immutable
class GymProblemBarName extends GymProblem {
  const GymProblemBarName() : super();

  static GymProblemBarName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymProblemBarName();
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

    return other is GymProblemBarName;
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

    return fullString ?? 'GymProblemBarName';
  }
}

@immutable
class GymProblemPlates extends GymProblem {
  const GymProblemPlates() : super();

  static GymProblemPlates load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymProblemPlates();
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

    return other is GymProblemPlates;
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

    return fullString ?? 'GymProblemPlates';
  }
}

@immutable
class GymProblemDumbbells extends GymProblem {
  const GymProblemDumbbells() : super();

  static GymProblemDumbbells load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymProblemDumbbells();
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

    return other is GymProblemDumbbells;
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

    return fullString ?? 'GymProblemDumbbells';
  }
}

@immutable
class GymProblemKettlebells extends GymProblem {
  const GymProblemKettlebells() : super();

  static GymProblemKettlebells load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymProblemKettlebells();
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

    return other is GymProblemKettlebells;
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

    return fullString ?? 'GymProblemKettlebells';
  }
}

@immutable
class GymProblemTooMany extends GymProblem {
  const GymProblemTooMany() : super();

  static GymProblemTooMany load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GymProblemTooMany();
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

    return other is GymProblemTooMany;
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

    return fullString ?? 'GymProblemTooMany';
  }
}
