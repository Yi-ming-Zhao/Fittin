// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class AnswerEnd {
  const AnswerEnd();

  void serialize(BinarySerializer serializer);

  static AnswerEnd deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return AnswerEndOpen.load(deserializer);
      case 1: return AnswerEndDone.load(deserializer);
      case 2: return AnswerEndStopped.load(deserializer);
      case 3: return AnswerEndLength.load(deserializer);
      case 4: return AnswerEndCut.load(deserializer);
      default: throw Exception('Unknown variant index for AnswerEnd: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static AnswerEnd bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AnswerEnd.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class AnswerEndOpen extends AnswerEnd {
  const AnswerEndOpen(
  ) : super();

  static AnswerEndOpen load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AnswerEndOpen(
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

    return other is AnswerEndOpen;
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

    return fullString ?? 'AnswerEndOpen';
  }
}

@immutable
class AnswerEndDone extends AnswerEnd {
  const AnswerEndDone(
  ) : super();

  static AnswerEndDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AnswerEndDone(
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

    return other is AnswerEndDone;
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

    return fullString ?? 'AnswerEndDone';
  }
}

@immutable
class AnswerEndStopped extends AnswerEnd {
  const AnswerEndStopped(
  ) : super();

  static AnswerEndStopped load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AnswerEndStopped(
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

    return other is AnswerEndStopped;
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

    return fullString ?? 'AnswerEndStopped';
  }
}

@immutable
class AnswerEndLength extends AnswerEnd {
  const AnswerEndLength(
  ) : super();

  static AnswerEndLength load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AnswerEndLength(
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

    return other is AnswerEndLength;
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

    return fullString ?? 'AnswerEndLength';
  }
}

@immutable
class AnswerEndCut extends AnswerEnd {
  const AnswerEndCut(
  ) : super();

  static AnswerEndCut load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AnswerEndCut(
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

    return other is AnswerEndCut;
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

    return fullString ?? 'AnswerEndCut';
  }
}
