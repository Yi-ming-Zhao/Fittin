// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class DayOf {
  const DayOf();

  void serialize(BinarySerializer serializer);

  static DayOf deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return DayOfStart.load(deserializer);
      case 1: return DayOfEnd.load(deserializer);
      case 2: return DayOfSession.load(deserializer);
      default: throw Exception('Unknown variant index for DayOf: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static DayOf bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DayOf.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class DayOfStart extends DayOf {
  const DayOfStart(
  ) : super();

  static DayOfStart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DayOfStart(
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

    return other is DayOfStart;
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

    return fullString ?? 'DayOfStart';
  }
}

@immutable
class DayOfEnd extends DayOf {
  const DayOfEnd(
  ) : super();

  static DayOfEnd load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DayOfEnd(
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

    return other is DayOfEnd;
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

    return fullString ?? 'DayOfEnd';
  }
}

@immutable
class DayOfSession extends DayOf {
  const DayOfSession(
  ) : super();

  static DayOfSession load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DayOfSession(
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

    return other is DayOfSession;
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

    return fullString ?? 'DayOfSession';
  }
}
