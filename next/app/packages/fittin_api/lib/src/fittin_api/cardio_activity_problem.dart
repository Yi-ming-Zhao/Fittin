// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class CardioActivityProblem {
  const CardioActivityProblem();

  void serialize(BinarySerializer serializer);

  static CardioActivityProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return CardioActivityProblemNoName.load(deserializer);
      case 1: return CardioActivityProblemName.load(deserializer);
      default: throw Exception('Unknown variant index for CardioActivityProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static CardioActivityProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioActivityProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class CardioActivityProblemNoName extends CardioActivityProblem {
  const CardioActivityProblemNoName(
  ) : super();

  static CardioActivityProblemNoName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioActivityProblemNoName(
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

    return other is CardioActivityProblemNoName;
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

    return fullString ?? 'CardioActivityProblemNoName';
  }
}

@immutable
class CardioActivityProblemName extends CardioActivityProblem {
  const CardioActivityProblemName(
  ) : super();

  static CardioActivityProblemName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioActivityProblemName(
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

    return other is CardioActivityProblemName;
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

    return fullString ?? 'CardioActivityProblemName';
  }
}
