// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Sureness {
  const Sureness();

  void serialize(BinarySerializer serializer);

  static Sureness deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return SurenessHigh.load(deserializer);
      case 1:
        return SurenessMedium.load(deserializer);
      case 2:
        return SurenessLow.load(deserializer);
      default:
        throw Exception('Unknown variant index for Sureness: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Sureness bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Sureness.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class SurenessHigh extends Sureness {
  const SurenessHigh() : super();

  static SurenessHigh load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SurenessHigh();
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

    return other is SurenessHigh;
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

    return fullString ?? 'SurenessHigh';
  }
}

@immutable
class SurenessMedium extends Sureness {
  const SurenessMedium() : super();

  static SurenessMedium load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SurenessMedium();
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

    return other is SurenessMedium;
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

    return fullString ?? 'SurenessMedium';
  }
}

@immutable
class SurenessLow extends Sureness {
  const SurenessLow() : super();

  static SurenessLow load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SurenessLow();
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

    return other is SurenessLow;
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

    return fullString ?? 'SurenessLow';
  }
}
