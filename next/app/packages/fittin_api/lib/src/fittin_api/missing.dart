// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Missing {
  const Missing();

  void serialize(BinarySerializer serializer);

  static Missing deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return MissingMax.load(deserializer);
      case 1:
        return MissingWorkingWeight.load(deserializer);
      case 2:
        return MissingTopSet.load(deserializer);
      default:
        throw Exception('Unknown variant index for Missing: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Missing bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Missing.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class MissingMax extends Missing {
  const MissingMax() : super();

  static MissingMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MissingMax();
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

    return other is MissingMax;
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

    return fullString ?? 'MissingMax';
  }
}

@immutable
class MissingWorkingWeight extends Missing {
  const MissingWorkingWeight() : super();

  static MissingWorkingWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MissingWorkingWeight();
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

    return other is MissingWorkingWeight;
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

    return fullString ?? 'MissingWorkingWeight';
  }
}

@immutable
class MissingTopSet extends Missing {
  const MissingTopSet() : super();

  static MissingTopSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MissingTopSet();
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

    return other is MissingTopSet;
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

    return fullString ?? 'MissingTopSet';
  }
}
