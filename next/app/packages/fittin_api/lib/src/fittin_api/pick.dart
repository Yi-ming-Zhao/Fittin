// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Pick {
  const Pick();

  void serialize(BinarySerializer serializer);

  static Pick deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return PickNearest.load(deserializer);
      case 1:
        return PickHeavier.load(deserializer);
      case 2:
        return PickLighter.load(deserializer);
      default:
        throw Exception('Unknown variant index for Pick: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Pick bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Pick.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class PickNearest extends Pick {
  const PickNearest() : super();

  static PickNearest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PickNearest();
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

    return other is PickNearest;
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

    return fullString ?? 'PickNearest';
  }
}

@immutable
class PickHeavier extends Pick {
  const PickHeavier() : super();

  static PickHeavier load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PickHeavier();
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

    return other is PickHeavier;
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

    return fullString ?? 'PickHeavier';
  }
}

@immutable
class PickLighter extends Pick {
  const PickLighter() : super();

  static PickLighter load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PickLighter();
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

    return other is PickLighter;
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

    return fullString ?? 'PickLighter';
  }
}
