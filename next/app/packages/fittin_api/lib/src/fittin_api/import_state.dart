// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ImportState {
  const ImportState();

  void serialize(BinarySerializer serializer);

  static ImportState deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ImportStateNew.load(deserializer);
      case 1: return ImportStateImported.load(deserializer);
      case 2: return ImportStateDeleted.load(deserializer);
      case 3: return ImportStateSimilar.load(deserializer);
      default: throw Exception('Unknown variant index for ImportState: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ImportState bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportState.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ImportStateNew extends ImportState {
  const ImportStateNew(
  ) : super();

  static ImportStateNew load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportStateNew(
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

    return other is ImportStateNew;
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

    return fullString ?? 'ImportStateNew';
  }
}

@immutable
class ImportStateImported extends ImportState {
  const ImportStateImported(
  ) : super();

  static ImportStateImported load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportStateImported(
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

    return other is ImportStateImported;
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

    return fullString ?? 'ImportStateImported';
  }
}

@immutable
class ImportStateDeleted extends ImportState {
  const ImportStateDeleted(
  ) : super();

  static ImportStateDeleted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportStateDeleted(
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

    return other is ImportStateDeleted;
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

    return fullString ?? 'ImportStateDeleted';
  }
}

@immutable
class ImportStateSimilar extends ImportState {
  const ImportStateSimilar(
  ) : super();

  static ImportStateSimilar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportStateSimilar(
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

    return other is ImportStateSimilar;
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

    return fullString ?? 'ImportStateSimilar';
  }
}
