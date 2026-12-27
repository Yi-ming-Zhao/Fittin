// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class WeightUnit {
  const WeightUnit();

  void serialize(BinarySerializer serializer);

  static WeightUnit deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return WeightUnitKg.load(deserializer);
      case 1:
        return WeightUnitLbs.load(deserializer);
      default:
        throw Exception('Unknown variant index for WeightUnit: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static WeightUnit bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WeightUnit.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class WeightUnitKg extends WeightUnit {
  const WeightUnitKg() : super();

  static WeightUnitKg load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeightUnitKg();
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

    return other is WeightUnitKg;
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

    return fullString ?? 'WeightUnitKg';
  }
}

@immutable
class WeightUnitLbs extends WeightUnit {
  const WeightUnitLbs() : super();

  static WeightUnitLbs load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeightUnitLbs();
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

    return other is WeightUnitLbs;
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

    return fullString ?? 'WeightUnitLbs';
  }
}
