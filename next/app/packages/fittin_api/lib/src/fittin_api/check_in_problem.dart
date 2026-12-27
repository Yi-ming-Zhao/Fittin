// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class CheckInProblem {
  const CheckInProblem();

  void serialize(BinarySerializer serializer);

  static CheckInProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return CheckInProblemScale.load(deserializer);
      case 1: return CheckInProblemDiscomfort.load(deserializer);
      case 2: return CheckInProblemWords.load(deserializer);
      case 3: return CheckInProblemSleepHours.load(deserializer);
      case 4: return CheckInProblemHeartRate.load(deserializer);
      case 5: return CheckInProblemHrv.load(deserializer);
      default: throw Exception('Unknown variant index for CheckInProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static CheckInProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CheckInProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class CheckInProblemScale extends CheckInProblem {
  const CheckInProblemScale(
  ) : super();

  static CheckInProblemScale load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInProblemScale(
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

    return other is CheckInProblemScale;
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

    return fullString ?? 'CheckInProblemScale';
  }
}

@immutable
class CheckInProblemDiscomfort extends CheckInProblem {
  const CheckInProblemDiscomfort(
  ) : super();

  static CheckInProblemDiscomfort load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInProblemDiscomfort(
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

    return other is CheckInProblemDiscomfort;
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

    return fullString ?? 'CheckInProblemDiscomfort';
  }
}

@immutable
class CheckInProblemWords extends CheckInProblem {
  const CheckInProblemWords(
  ) : super();

  static CheckInProblemWords load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInProblemWords(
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

    return other is CheckInProblemWords;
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

    return fullString ?? 'CheckInProblemWords';
  }
}

@immutable
class CheckInProblemSleepHours extends CheckInProblem {
  const CheckInProblemSleepHours(
  ) : super();

  static CheckInProblemSleepHours load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInProblemSleepHours(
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

    return other is CheckInProblemSleepHours;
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

    return fullString ?? 'CheckInProblemSleepHours';
  }
}

@immutable
class CheckInProblemHeartRate extends CheckInProblem {
  const CheckInProblemHeartRate(
  ) : super();

  static CheckInProblemHeartRate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInProblemHeartRate(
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

    return other is CheckInProblemHeartRate;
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

    return fullString ?? 'CheckInProblemHeartRate';
  }
}

@immutable
class CheckInProblemHrv extends CheckInProblem {
  const CheckInProblemHrv(
  ) : super();

  static CheckInProblemHrv load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CheckInProblemHrv(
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

    return other is CheckInProblemHrv;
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

    return fullString ?? 'CheckInProblemHrv';
  }
}
