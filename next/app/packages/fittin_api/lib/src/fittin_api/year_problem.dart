// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class YearProblem {
  const YearProblem();

  void serialize(BinarySerializer serializer);

  static YearProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return YearProblemName.load(deserializer);
      case 1: return YearProblemOverlap.load(deserializer);
      case 2: return YearProblemPast.load(deserializer);
      case 3: return YearProblemNumber.load(deserializer);
      case 4: return YearProblemUnreadable.load(deserializer);
      default: throw Exception('Unknown variant index for YearProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static YearProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = YearProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class YearProblemName extends YearProblem {
  const YearProblemName(
  ) : super();

  static YearProblemName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearProblemName(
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

    return other is YearProblemName;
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

    return fullString ?? 'YearProblemName';
  }
}

@immutable
class YearProblemOverlap extends YearProblem {
  const YearProblemOverlap(
  ) : super();

  static YearProblemOverlap load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearProblemOverlap(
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

    return other is YearProblemOverlap;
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

    return fullString ?? 'YearProblemOverlap';
  }
}

@immutable
class YearProblemPast extends YearProblem {
  const YearProblemPast(
  ) : super();

  static YearProblemPast load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearProblemPast(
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

    return other is YearProblemPast;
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

    return fullString ?? 'YearProblemPast';
  }
}

@immutable
class YearProblemNumber extends YearProblem {
  const YearProblemNumber(
  ) : super();

  static YearProblemNumber load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearProblemNumber(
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

    return other is YearProblemNumber;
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

    return fullString ?? 'YearProblemNumber';
  }
}

@immutable
class YearProblemUnreadable extends YearProblem {
  const YearProblemUnreadable(
  ) : super();

  static YearProblemUnreadable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearProblemUnreadable(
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

    return other is YearProblemUnreadable;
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

    return fullString ?? 'YearProblemUnreadable';
  }
}
