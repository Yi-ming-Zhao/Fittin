// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ImportNote {
  const ImportNote();

  void serialize(BinarySerializer serializer);

  static ImportNote deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ImportNoteEmptyParts.load(deserializer);
      case 1:
        return ImportNoteDropSetsLeftOut.load(deserializer);
      case 2:
        return ImportNoteNumbersMoved.load(deserializer);
      case 3:
        return ImportNoteCableStackInKilograms.load(deserializer);
      case 4:
        return ImportNoteRulesLeftOut.load(deserializer);
      case 5:
        return ImportNoteOwnMax.load(deserializer);
      default:
        throw Exception('Unknown variant index for ImportNote: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static ImportNote bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportNote.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ImportNoteEmptyParts extends ImportNote {
  const ImportNoteEmptyParts() : super();

  static ImportNoteEmptyParts load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteEmptyParts();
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

    return other is ImportNoteEmptyParts;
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

    return fullString ?? 'ImportNoteEmptyParts';
  }
}

@immutable
class ImportNoteDropSetsLeftOut extends ImportNote {
  const ImportNoteDropSetsLeftOut() : super();

  static ImportNoteDropSetsLeftOut load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteDropSetsLeftOut();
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

    return other is ImportNoteDropSetsLeftOut;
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

    return fullString ?? 'ImportNoteDropSetsLeftOut';
  }
}

@immutable
class ImportNoteNumbersMoved extends ImportNote {
  const ImportNoteNumbersMoved() : super();

  static ImportNoteNumbersMoved load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteNumbersMoved();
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

    return other is ImportNoteNumbersMoved;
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

    return fullString ?? 'ImportNoteNumbersMoved';
  }
}

@immutable
class ImportNoteCableStackInKilograms extends ImportNote {
  const ImportNoteCableStackInKilograms() : super();

  static ImportNoteCableStackInKilograms load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteCableStackInKilograms();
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

    return other is ImportNoteCableStackInKilograms;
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

    return fullString ?? 'ImportNoteCableStackInKilograms';
  }
}

@immutable
class ImportNoteRulesLeftOut extends ImportNote {
  const ImportNoteRulesLeftOut() : super();

  static ImportNoteRulesLeftOut load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteRulesLeftOut();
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

    return other is ImportNoteRulesLeftOut;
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

    return fullString ?? 'ImportNoteRulesLeftOut';
  }
}

@immutable
class ImportNoteOwnMax extends ImportNote {
  const ImportNoteOwnMax() : super();

  static ImportNoteOwnMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportNoteOwnMax();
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

    return other is ImportNoteOwnMax;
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

    return fullString ?? 'ImportNoteOwnMax';
  }
}
