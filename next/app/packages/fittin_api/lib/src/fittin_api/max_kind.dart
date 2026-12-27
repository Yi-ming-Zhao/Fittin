// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class MaxKind {
  const MaxKind();

  void serialize(BinarySerializer serializer);

  static MaxKind deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return MaxKindTrainingMax.load(deserializer);
      case 1:
        return MaxKindOneRepMax.load(deserializer);
      case 2:
        return MaxKindFiveRepMax.load(deserializer);
      default:
        throw Exception('Unknown variant index for MaxKind: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static MaxKind bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MaxKind.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class MaxKindTrainingMax extends MaxKind {
  const MaxKindTrainingMax() : super();

  static MaxKindTrainingMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MaxKindTrainingMax();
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

    return other is MaxKindTrainingMax;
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

    return fullString ?? 'MaxKindTrainingMax';
  }
}

@immutable
class MaxKindOneRepMax extends MaxKind {
  const MaxKindOneRepMax() : super();

  static MaxKindOneRepMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MaxKindOneRepMax();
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

    return other is MaxKindOneRepMax;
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

    return fullString ?? 'MaxKindOneRepMax';
  }
}

@immutable
class MaxKindFiveRepMax extends MaxKind {
  const MaxKindFiveRepMax() : super();

  static MaxKindFiveRepMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MaxKindFiveRepMax();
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

    return other is MaxKindFiveRepMax;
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

    return fullString ?? 'MaxKindFiveRepMax';
  }
}
