// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class WeekKind {
  const WeekKind();

  void serialize(BinarySerializer serializer);

  static WeekKind deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return WeekKindNormal.load(deserializer);
      case 1:
        return WeekKindDeload.load(deserializer);
      case 2:
        return WeekKindTaper.load(deserializer);
      case 3:
        return WeekKindTest.load(deserializer);
      default:
        throw Exception('Unknown variant index for WeekKind: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static WeekKind bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WeekKind.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class WeekKindNormal extends WeekKind {
  const WeekKindNormal() : super();

  static WeekKindNormal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeekKindNormal();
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

    return other is WeekKindNormal;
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

    return fullString ?? 'WeekKindNormal';
  }
}

@immutable
class WeekKindDeload extends WeekKind {
  const WeekKindDeload() : super();

  static WeekKindDeload load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeekKindDeload();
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

    return other is WeekKindDeload;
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

    return fullString ?? 'WeekKindDeload';
  }
}

@immutable
class WeekKindTaper extends WeekKind {
  const WeekKindTaper() : super();

  static WeekKindTaper load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeekKindTaper();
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

    return other is WeekKindTaper;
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

    return fullString ?? 'WeekKindTaper';
  }
}

@immutable
class WeekKindTest extends WeekKind {
  const WeekKindTest() : super();

  static WeekKindTest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeekKindTest();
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

    return other is WeekKindTest;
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

    return fullString ?? 'WeekKindTest';
  }
}
