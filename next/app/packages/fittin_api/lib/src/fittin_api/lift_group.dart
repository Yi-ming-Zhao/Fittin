// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class LiftGroup {
  const LiftGroup();

  void serialize(BinarySerializer serializer);

  static LiftGroup deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return LiftGroupSquat.load(deserializer);
      case 1:
        return LiftGroupBench.load(deserializer);
      case 2:
        return LiftGroupDeadlift.load(deserializer);
      case 3:
        return LiftGroupOther.load(deserializer);
      default:
        throw Exception('Unknown variant index for LiftGroup: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static LiftGroup bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LiftGroup.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class LiftGroupSquat extends LiftGroup {
  const LiftGroupSquat() : super();

  static LiftGroupSquat load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftGroupSquat();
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

    return other is LiftGroupSquat;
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

    return fullString ?? 'LiftGroupSquat';
  }
}

@immutable
class LiftGroupBench extends LiftGroup {
  const LiftGroupBench() : super();

  static LiftGroupBench load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftGroupBench();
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

    return other is LiftGroupBench;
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

    return fullString ?? 'LiftGroupBench';
  }
}

@immutable
class LiftGroupDeadlift extends LiftGroup {
  const LiftGroupDeadlift() : super();

  static LiftGroupDeadlift load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftGroupDeadlift();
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

    return other is LiftGroupDeadlift;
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

    return fullString ?? 'LiftGroupDeadlift';
  }
}

@immutable
class LiftGroupOther extends LiftGroup {
  const LiftGroupOther() : super();

  static LiftGroupOther load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LiftGroupOther();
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

    return other is LiftGroupOther;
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

    return fullString ?? 'LiftGroupOther';
  }
}
