// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ImportProblem {
  const ImportProblem();

  void serialize(BinarySerializer serializer);

  static ImportProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ImportProblemEmpty.load(deserializer);
      case 1: return ImportProblemTooLarge.load(deserializer);
      case 2: return ImportProblemUnknown.load(deserializer);
      case 3: return ImportProblemDamaged.load(deserializer);
      case 4: return ImportProblemNothing.load(deserializer);
      default: throw Exception('Unknown variant index for ImportProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ImportProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ImportProblemEmpty extends ImportProblem {
  const ImportProblemEmpty(
  ) : super();

  static ImportProblemEmpty load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportProblemEmpty(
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

    return other is ImportProblemEmpty;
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

    return fullString ?? 'ImportProblemEmpty';
  }
}

@immutable
class ImportProblemTooLarge extends ImportProblem {
  const ImportProblemTooLarge(
  ) : super();

  static ImportProblemTooLarge load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportProblemTooLarge(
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

    return other is ImportProblemTooLarge;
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

    return fullString ?? 'ImportProblemTooLarge';
  }
}

@immutable
class ImportProblemUnknown extends ImportProblem {
  const ImportProblemUnknown(
  ) : super();

  static ImportProblemUnknown load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportProblemUnknown(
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

    return other is ImportProblemUnknown;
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

    return fullString ?? 'ImportProblemUnknown';
  }
}

@immutable
class ImportProblemDamaged extends ImportProblem {
  const ImportProblemDamaged(
  ) : super();

  static ImportProblemDamaged load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportProblemDamaged(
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

    return other is ImportProblemDamaged;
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

    return fullString ?? 'ImportProblemDamaged';
  }
}

@immutable
class ImportProblemNothing extends ImportProblem {
  const ImportProblemNothing(
  ) : super();

  static ImportProblemNothing load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportProblemNothing(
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

    return other is ImportProblemNothing;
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

    return fullString ?? 'ImportProblemNothing';
  }
}
