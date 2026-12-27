// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class CardioSource {
  const CardioSource();

  void serialize(BinarySerializer serializer);

  static CardioSource deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return CardioSourceManual.load(deserializer);
      case 1: return CardioSourceDevice.load(deserializer);
      case 2: return CardioSourceTimer.load(deserializer);
      case 3: return CardioSourceGpx.load(deserializer);
      case 4: return CardioSourceTcx.load(deserializer);
      case 5: return CardioSourceFit.load(deserializer);
      case 6: return CardioSourceCsv.load(deserializer);
      default: throw Exception('Unknown variant index for CardioSource: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static CardioSource bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioSource.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class CardioSourceManual extends CardioSource {
  const CardioSourceManual(
  ) : super();

  static CardioSourceManual load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioSourceManual(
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

    return other is CardioSourceManual;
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

    return fullString ?? 'CardioSourceManual';
  }
}

@immutable
class CardioSourceDevice extends CardioSource {
  const CardioSourceDevice(
  ) : super();

  static CardioSourceDevice load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioSourceDevice(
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

    return other is CardioSourceDevice;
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

    return fullString ?? 'CardioSourceDevice';
  }
}

@immutable
class CardioSourceTimer extends CardioSource {
  const CardioSourceTimer(
  ) : super();

  static CardioSourceTimer load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioSourceTimer(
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

    return other is CardioSourceTimer;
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

    return fullString ?? 'CardioSourceTimer';
  }
}

@immutable
class CardioSourceGpx extends CardioSource {
  const CardioSourceGpx(
  ) : super();

  static CardioSourceGpx load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioSourceGpx(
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

    return other is CardioSourceGpx;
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

    return fullString ?? 'CardioSourceGpx';
  }
}

@immutable
class CardioSourceTcx extends CardioSource {
  const CardioSourceTcx(
  ) : super();

  static CardioSourceTcx load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioSourceTcx(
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

    return other is CardioSourceTcx;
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

    return fullString ?? 'CardioSourceTcx';
  }
}

@immutable
class CardioSourceFit extends CardioSource {
  const CardioSourceFit(
  ) : super();

  static CardioSourceFit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioSourceFit(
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

    return other is CardioSourceFit;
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

    return fullString ?? 'CardioSourceFit';
  }
}

@immutable
class CardioSourceCsv extends CardioSource {
  const CardioSourceCsv(
  ) : super();

  static CardioSourceCsv load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioSourceCsv(
    );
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

    return other is CardioSourceCsv;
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

    return fullString ?? 'CardioSourceCsv';
  }
}
