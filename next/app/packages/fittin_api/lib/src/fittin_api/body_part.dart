// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class BodyPart {
  const BodyPart();

  void serialize(BinarySerializer serializer);

  static BodyPart deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return BodyPartShoulder.load(deserializer);
      case 1: return BodyPartBack.load(deserializer);
      case 2: return BodyPartElbow.load(deserializer);
      case 3: return BodyPartHip.load(deserializer);
      case 4: return BodyPartKnee.load(deserializer);
      case 5: return BodyPartOther.load(deserializer);
      default: throw Exception('Unknown variant index for BodyPart: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static BodyPart bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BodyPart.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class BodyPartShoulder extends BodyPart {
  const BodyPartShoulder(
  ) : super();

  static BodyPartShoulder load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyPartShoulder(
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

    return other is BodyPartShoulder;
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

    return fullString ?? 'BodyPartShoulder';
  }
}

@immutable
class BodyPartBack extends BodyPart {
  const BodyPartBack(
  ) : super();

  static BodyPartBack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyPartBack(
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

    return other is BodyPartBack;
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

    return fullString ?? 'BodyPartBack';
  }
}

@immutable
class BodyPartElbow extends BodyPart {
  const BodyPartElbow(
  ) : super();

  static BodyPartElbow load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyPartElbow(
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

    return other is BodyPartElbow;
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

    return fullString ?? 'BodyPartElbow';
  }
}

@immutable
class BodyPartHip extends BodyPart {
  const BodyPartHip(
  ) : super();

  static BodyPartHip load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyPartHip(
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

    return other is BodyPartHip;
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

    return fullString ?? 'BodyPartHip';
  }
}

@immutable
class BodyPartKnee extends BodyPart {
  const BodyPartKnee(
  ) : super();

  static BodyPartKnee load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyPartKnee(
    );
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

    return other is BodyPartKnee;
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

    return fullString ?? 'BodyPartKnee';
  }
}

@immutable
class BodyPartOther extends BodyPart {
  const BodyPartOther(
  ) : super();

  static BodyPartOther load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyPartOther(
    );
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

    return other is BodyPartOther;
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

    return fullString ?? 'BodyPartOther';
  }
}
