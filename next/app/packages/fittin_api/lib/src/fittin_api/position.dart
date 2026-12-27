// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Position {
  const Position();

  void serialize(BinarySerializer serializer);

  static Position deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return PositionStanding.load(deserializer);
      case 1:
        return PositionSeated.load(deserializer);
      case 2:
        return PositionSupine.load(deserializer);
      case 3:
        return PositionProne.load(deserializer);
      case 4:
        return PositionIncline.load(deserializer);
      case 5:
        return PositionDecline.load(deserializer);
      case 6:
        return PositionHanging.load(deserializer);
      case 7:
        return PositionKneeling.load(deserializer);
      default:
        throw Exception('Unknown variant index for Position: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Position bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Position.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class PositionStanding extends Position {
  const PositionStanding() : super();

  static PositionStanding load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionStanding();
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

    return other is PositionStanding;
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

    return fullString ?? 'PositionStanding';
  }
}

@immutable
class PositionSeated extends Position {
  const PositionSeated() : super();

  static PositionSeated load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionSeated();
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

    return other is PositionSeated;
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

    return fullString ?? 'PositionSeated';
  }
}

@immutable
class PositionSupine extends Position {
  const PositionSupine() : super();

  static PositionSupine load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionSupine();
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

    return other is PositionSupine;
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

    return fullString ?? 'PositionSupine';
  }
}

@immutable
class PositionProne extends Position {
  const PositionProne() : super();

  static PositionProne load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionProne();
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

    return other is PositionProne;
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

    return fullString ?? 'PositionProne';
  }
}

@immutable
class PositionIncline extends Position {
  const PositionIncline() : super();

  static PositionIncline load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionIncline();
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

    return other is PositionIncline;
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

    return fullString ?? 'PositionIncline';
  }
}

@immutable
class PositionDecline extends Position {
  const PositionDecline() : super();

  static PositionDecline load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionDecline();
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

    return other is PositionDecline;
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

    return fullString ?? 'PositionDecline';
  }
}

@immutable
class PositionHanging extends Position {
  const PositionHanging() : super();

  static PositionHanging load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionHanging();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PositionHanging;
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

    return fullString ?? 'PositionHanging';
  }
}

@immutable
class PositionKneeling extends Position {
  const PositionKneeling() : super();

  static PositionKneeling load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PositionKneeling();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PositionKneeling;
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

    return fullString ?? 'PositionKneeling';
  }
}
