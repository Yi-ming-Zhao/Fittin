// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class LoggingMode {
  const LoggingMode();

  void serialize(BinarySerializer serializer);

  static LoggingMode deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return LoggingModeCards.load(deserializer);
      case 1:
        return LoggingModeList.load(deserializer);
      default:
        throw Exception('Unknown variant index for LoggingMode: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static LoggingMode bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LoggingMode.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class LoggingModeCards extends LoggingMode {
  const LoggingModeCards() : super();

  static LoggingModeCards load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoggingModeCards();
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

    return other is LoggingModeCards;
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

    return fullString ?? 'LoggingModeCards';
  }
}

@immutable
class LoggingModeList extends LoggingMode {
  const LoggingModeList() : super();

  static LoggingModeList load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoggingModeList();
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

    return other is LoggingModeList;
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

    return fullString ?? 'LoggingModeList';
  }
}
