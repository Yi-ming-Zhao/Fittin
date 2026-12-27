// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class AgentFaultKind {
  const AgentFaultKind();

  void serialize(BinarySerializer serializer);

  static AgentFaultKind deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return AgentFaultKindNoSetup.load(deserializer);
      case 1: return AgentFaultKindNoKey.load(deserializer);
      case 2: return AgentFaultKindKey.load(deserializer);
      case 3: return AgentFaultKindNotFound.load(deserializer);
      case 4: return AgentFaultKindLimit.load(deserializer);
      case 5: return AgentFaultKindService.load(deserializer);
      case 6: return AgentFaultKindRefused.load(deserializer);
      case 7: return AgentFaultKindUnreachable.load(deserializer);
      case 8: return AgentFaultKindTimedOut.load(deserializer);
      case 9: return AgentFaultKindNotAnAnswer.load(deserializer);
      case 10: return AgentFaultKindCut.load(deserializer);
      case 11: return AgentFaultKindTooLong.load(deserializer);
      case 12: return AgentFaultKindTooManySteps.load(deserializer);
      case 13: return AgentFaultKindInterrupted.load(deserializer);
      default: throw Exception('Unknown variant index for AgentFaultKind: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static AgentFaultKind bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentFaultKind.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class AgentFaultKindNoSetup extends AgentFaultKind {
  const AgentFaultKindNoSetup(
  ) : super();

  static AgentFaultKindNoSetup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindNoSetup(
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

    return other is AgentFaultKindNoSetup;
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

    return fullString ?? 'AgentFaultKindNoSetup';
  }
}

@immutable
class AgentFaultKindNoKey extends AgentFaultKind {
  const AgentFaultKindNoKey(
  ) : super();

  static AgentFaultKindNoKey load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindNoKey(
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

    return other is AgentFaultKindNoKey;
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

    return fullString ?? 'AgentFaultKindNoKey';
  }
}

@immutable
class AgentFaultKindKey extends AgentFaultKind {
  const AgentFaultKindKey(
  ) : super();

  static AgentFaultKindKey load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindKey(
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

    return other is AgentFaultKindKey;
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

    return fullString ?? 'AgentFaultKindKey';
  }
}

@immutable
class AgentFaultKindNotFound extends AgentFaultKind {
  const AgentFaultKindNotFound(
  ) : super();

  static AgentFaultKindNotFound load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindNotFound(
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

    return other is AgentFaultKindNotFound;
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

    return fullString ?? 'AgentFaultKindNotFound';
  }
}

@immutable
class AgentFaultKindLimit extends AgentFaultKind {
  const AgentFaultKindLimit(
  ) : super();

  static AgentFaultKindLimit load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindLimit(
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

    return other is AgentFaultKindLimit;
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

    return fullString ?? 'AgentFaultKindLimit';
  }
}

@immutable
class AgentFaultKindService extends AgentFaultKind {
  const AgentFaultKindService(
  ) : super();

  static AgentFaultKindService load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindService(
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

    return other is AgentFaultKindService;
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

    return fullString ?? 'AgentFaultKindService';
  }
}

@immutable
class AgentFaultKindRefused extends AgentFaultKind {
  const AgentFaultKindRefused(
  ) : super();

  static AgentFaultKindRefused load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindRefused(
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

    return other is AgentFaultKindRefused;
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

    return fullString ?? 'AgentFaultKindRefused';
  }
}

@immutable
class AgentFaultKindUnreachable extends AgentFaultKind {
  const AgentFaultKindUnreachable(
  ) : super();

  static AgentFaultKindUnreachable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindUnreachable(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentFaultKindUnreachable;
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

    return fullString ?? 'AgentFaultKindUnreachable';
  }
}

@immutable
class AgentFaultKindTimedOut extends AgentFaultKind {
  const AgentFaultKindTimedOut(
  ) : super();

  static AgentFaultKindTimedOut load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindTimedOut(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentFaultKindTimedOut;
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

    return fullString ?? 'AgentFaultKindTimedOut';
  }
}

@immutable
class AgentFaultKindNotAnAnswer extends AgentFaultKind {
  const AgentFaultKindNotAnAnswer(
  ) : super();

  static AgentFaultKindNotAnAnswer load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindNotAnAnswer(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentFaultKindNotAnAnswer;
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

    return fullString ?? 'AgentFaultKindNotAnAnswer';
  }
}

@immutable
class AgentFaultKindCut extends AgentFaultKind {
  const AgentFaultKindCut(
  ) : super();

  static AgentFaultKindCut load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindCut(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentFaultKindCut;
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

    return fullString ?? 'AgentFaultKindCut';
  }
}

@immutable
class AgentFaultKindTooLong extends AgentFaultKind {
  const AgentFaultKindTooLong(
  ) : super();

  static AgentFaultKindTooLong load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindTooLong(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentFaultKindTooLong;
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

    return fullString ?? 'AgentFaultKindTooLong';
  }
}

@immutable
class AgentFaultKindTooManySteps extends AgentFaultKind {
  const AgentFaultKindTooManySteps(
  ) : super();

  static AgentFaultKindTooManySteps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindTooManySteps(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentFaultKindTooManySteps;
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

    return fullString ?? 'AgentFaultKindTooManySteps';
  }
}

@immutable
class AgentFaultKindInterrupted extends AgentFaultKind {
  const AgentFaultKindInterrupted(
  ) : super();

  static AgentFaultKindInterrupted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentFaultKindInterrupted(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is AgentFaultKindInterrupted;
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

    return fullString ?? 'AgentFaultKindInterrupted';
  }
}
