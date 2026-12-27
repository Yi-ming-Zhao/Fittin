// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Status {
  const Status();

  void serialize(BinarySerializer serializer);

  static Status deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return StatusOpen.load(deserializer);
      case 1:
        return StatusFinished.load(deserializer);
      case 2:
        return StatusDiscarded.load(deserializer);
      default:
        throw Exception('Unknown variant index for Status: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Status bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Status.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class StatusOpen extends Status {
  const StatusOpen() : super();

  static StatusOpen load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StatusOpen();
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

    return other is StatusOpen;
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

    return fullString ?? 'StatusOpen';
  }
}

@immutable
class StatusFinished extends Status {
  const StatusFinished() : super();

  static StatusFinished load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StatusFinished();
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

    return other is StatusFinished;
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

    return fullString ?? 'StatusFinished';
  }
}

@immutable
class StatusDiscarded extends Status {
  const StatusDiscarded() : super();

  static StatusDiscarded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StatusDiscarded();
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

    return other is StatusDiscarded;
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

    return fullString ?? 'StatusDiscarded';
  }
}
