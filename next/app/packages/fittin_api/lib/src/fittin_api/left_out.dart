// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class LeftOut {
  const LeftOut();

  void serialize(BinarySerializer serializer);

  static LeftOut deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return LeftOutNoWeight.load(deserializer);
      case 1: return LeftOutNotComparable.load(deserializer);
      case 2: return LeftOutDrops.load(deserializer);
      case 3: return LeftOutAtMax.load(deserializer);
      default: throw Exception('Unknown variant index for LeftOut: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static LeftOut bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LeftOut.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class LeftOutNoWeight extends LeftOut {
  const LeftOutNoWeight(
  ) : super();

  static LeftOutNoWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LeftOutNoWeight(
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

    return other is LeftOutNoWeight;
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

    return fullString ?? 'LeftOutNoWeight';
  }
}

@immutable
class LeftOutNotComparable extends LeftOut {
  const LeftOutNotComparable(
  ) : super();

  static LeftOutNotComparable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LeftOutNotComparable(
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

    return other is LeftOutNotComparable;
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

    return fullString ?? 'LeftOutNotComparable';
  }
}

@immutable
class LeftOutDrops extends LeftOut {
  const LeftOutDrops(
  ) : super();

  static LeftOutDrops load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LeftOutDrops(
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

    return other is LeftOutDrops;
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

    return fullString ?? 'LeftOutDrops';
  }
}

@immutable
class LeftOutAtMax extends LeftOut {
  const LeftOutAtMax(
  ) : super();

  static LeftOutAtMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LeftOutAtMax(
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

    return other is LeftOutAtMax;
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

    return fullString ?? 'LeftOutAtMax';
  }
}
