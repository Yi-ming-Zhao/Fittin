// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Laterality {
  const Laterality();

  void serialize(BinarySerializer serializer);

  static Laterality deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return LateralityBilateral.load(deserializer);
      case 1:
        return LateralityUnilateral.load(deserializer);
      case 2:
        return LateralityAlternating.load(deserializer);
      default:
        throw Exception('Unknown variant index for Laterality: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Laterality bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Laterality.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class LateralityBilateral extends Laterality {
  const LateralityBilateral() : super();

  static LateralityBilateral load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LateralityBilateral();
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

    return other is LateralityBilateral;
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

    return fullString ?? 'LateralityBilateral';
  }
}

@immutable
class LateralityUnilateral extends Laterality {
  const LateralityUnilateral() : super();

  static LateralityUnilateral load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LateralityUnilateral();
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

    return other is LateralityUnilateral;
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

    return fullString ?? 'LateralityUnilateral';
  }
}

@immutable
class LateralityAlternating extends Laterality {
  const LateralityAlternating() : super();

  static LateralityAlternating load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LateralityAlternating();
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

    return other is LateralityAlternating;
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

    return fullString ?? 'LateralityAlternating';
  }
}
