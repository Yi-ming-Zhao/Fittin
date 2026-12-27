// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class LengthUnit {
  const LengthUnit();

  void serialize(BinarySerializer serializer);

  static LengthUnit deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return LengthUnitCm.load(deserializer);
      case 1: return LengthUnitInch.load(deserializer);
      default: throw Exception('Unknown variant index for LengthUnit: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static LengthUnit bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LengthUnit.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class LengthUnitCm extends LengthUnit {
  const LengthUnitCm(
  ) : super();

  static LengthUnitCm load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LengthUnitCm(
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

    return other is LengthUnitCm;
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

    return fullString ?? 'LengthUnitCm';
  }
}

@immutable
class LengthUnitInch extends LengthUnit {
  const LengthUnitInch(
  ) : super();

  static LengthUnitInch load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LengthUnitInch(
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

    return other is LengthUnitInch;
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

    return fullString ?? 'LengthUnitInch';
  }
}
