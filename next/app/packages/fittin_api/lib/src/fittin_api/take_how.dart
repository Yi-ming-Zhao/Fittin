// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TakeHow {
  const TakeHow();

  void serialize(BinarySerializer serializer);

  static TakeHow deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TakeHowAdd.load(deserializer);
      case 1: return TakeHowReplace.load(deserializer);
      default: throw Exception('Unknown variant index for TakeHow: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static TakeHow bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TakeHow.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TakeHowAdd extends TakeHow {
  const TakeHowAdd(
  ) : super();

  static TakeHowAdd load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TakeHowAdd(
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

    return other is TakeHowAdd;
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

    return fullString ?? 'TakeHowAdd';
  }
}

@immutable
class TakeHowReplace extends TakeHow {
  const TakeHowReplace(
  ) : super();

  static TakeHowReplace load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TakeHowReplace(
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

    return other is TakeHowReplace;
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

    return fullString ?? 'TakeHowReplace';
  }
}
