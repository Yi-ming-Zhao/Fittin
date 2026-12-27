// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ReadingSource {
  const ReadingSource();

  void serialize(BinarySerializer serializer);

  static ReadingSource deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ReadingSourceOwn.load(deserializer);
      case 1: return ReadingSourceDevice.load(deserializer);
      default: throw Exception('Unknown variant index for ReadingSource: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ReadingSource bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ReadingSource.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ReadingSourceOwn extends ReadingSource {
  const ReadingSourceOwn(
  ) : super();

  static ReadingSourceOwn load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReadingSourceOwn(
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

    return other is ReadingSourceOwn;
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

    return fullString ?? 'ReadingSourceOwn';
  }
}

@immutable
class ReadingSourceDevice extends ReadingSource {
  const ReadingSourceDevice(
  ) : super();

  static ReadingSourceDevice load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReadingSourceDevice(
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

    return other is ReadingSourceDevice;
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

    return fullString ?? 'ReadingSourceDevice';
  }
}
