// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Grip {
  const Grip();

  void serialize(BinarySerializer serializer);

  static Grip deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return GripStandard.load(deserializer);
      case 1:
        return GripPronated.load(deserializer);
      case 2:
        return GripSupinated.load(deserializer);
      case 3:
        return GripNeutral.load(deserializer);
      case 4:
        return GripMixed.load(deserializer);
      case 5:
        return GripHook.load(deserializer);
      default:
        throw Exception('Unknown variant index for Grip: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Grip bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Grip.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class GripStandard extends Grip {
  const GripStandard() : super();

  static GripStandard load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GripStandard();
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

    return other is GripStandard;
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

    return fullString ?? 'GripStandard';
  }
}

@immutable
class GripPronated extends Grip {
  const GripPronated() : super();

  static GripPronated load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GripPronated();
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

    return other is GripPronated;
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

    return fullString ?? 'GripPronated';
  }
}

@immutable
class GripSupinated extends Grip {
  const GripSupinated() : super();

  static GripSupinated load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GripSupinated();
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

    return other is GripSupinated;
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

    return fullString ?? 'GripSupinated';
  }
}

@immutable
class GripNeutral extends Grip {
  const GripNeutral() : super();

  static GripNeutral load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GripNeutral();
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

    return other is GripNeutral;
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

    return fullString ?? 'GripNeutral';
  }
}

@immutable
class GripMixed extends Grip {
  const GripMixed() : super();

  static GripMixed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GripMixed();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is GripMixed;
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

    return fullString ?? 'GripMixed';
  }
}

@immutable
class GripHook extends Grip {
  const GripHook() : super();

  static GripHook load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = GripHook();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is GripHook;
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

    return fullString ?? 'GripHook';
  }
}
