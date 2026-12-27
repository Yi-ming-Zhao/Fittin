// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ProgramCopy {
  const ProgramCopy();

  void serialize(BinarySerializer serializer);

  static ProgramCopy deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ProgramCopyOfBuiltin.load(deserializer);
      case 1: return ProgramCopyOfCurrent.load(deserializer);
      default: throw Exception('Unknown variant index for ProgramCopy: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ProgramCopy bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramCopy.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ProgramCopyOfBuiltin extends ProgramCopy {
  const ProgramCopyOfBuiltin(
  ) : super();

  static ProgramCopyOfBuiltin load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramCopyOfBuiltin(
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

    return other is ProgramCopyOfBuiltin;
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

    return fullString ?? 'ProgramCopyOfBuiltin';
  }
}

@immutable
class ProgramCopyOfCurrent extends ProgramCopy {
  const ProgramCopyOfCurrent(
  ) : super();

  static ProgramCopyOfCurrent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramCopyOfCurrent(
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

    return other is ProgramCopyOfCurrent;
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

    return fullString ?? 'ProgramCopyOfCurrent';
  }
}
