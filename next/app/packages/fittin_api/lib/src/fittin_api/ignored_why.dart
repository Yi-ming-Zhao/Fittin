// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class IgnoredWhy {
  const IgnoredWhy();

  void serialize(BinarySerializer serializer);

  static IgnoredWhy deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return IgnoredWhyNoSuchSet.load(deserializer);
      case 1: return IgnoredWhyNoSuchEntry.load(deserializer);
      case 2: return IgnoredWhyNoSuchCommand.load(deserializer);
      case 3: return IgnoredWhyIdTaken.load(deserializer);
      case 4: return IgnoredWhyTooMany.load(deserializer);
      case 5: return IgnoredWhyTooLong.load(deserializer);
      case 6: return IgnoredWhyDiscarded.load(deserializer);
      case 7: return IgnoredWhyNotDiscarded.load(deserializer);
      case 8: return IgnoredWhyNotFinished.load(deserializer);
      case 9: return IgnoredWhyAlreadyFinished.load(deserializer);
      case 10: return IgnoredWhyNothingLeft.load(deserializer);
      case 11: return IgnoredWhyAlreadyDone.load(deserializer);
      case 12: return IgnoredWhyPlanned.load(deserializer);
      case 13: return IgnoredWhyNotDone.load(deserializer);
      default: throw Exception('Unknown variant index for IgnoredWhy: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static IgnoredWhy bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = IgnoredWhy.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class IgnoredWhyNoSuchSet extends IgnoredWhy {
  const IgnoredWhyNoSuchSet(
  ) : super();

  static IgnoredWhyNoSuchSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyNoSuchSet(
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

    return other is IgnoredWhyNoSuchSet;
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

    return fullString ?? 'IgnoredWhyNoSuchSet';
  }
}

@immutable
class IgnoredWhyNoSuchEntry extends IgnoredWhy {
  const IgnoredWhyNoSuchEntry(
  ) : super();

  static IgnoredWhyNoSuchEntry load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyNoSuchEntry(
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

    return other is IgnoredWhyNoSuchEntry;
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

    return fullString ?? 'IgnoredWhyNoSuchEntry';
  }
}

@immutable
class IgnoredWhyNoSuchCommand extends IgnoredWhy {
  const IgnoredWhyNoSuchCommand(
  ) : super();

  static IgnoredWhyNoSuchCommand load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyNoSuchCommand(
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

    return other is IgnoredWhyNoSuchCommand;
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

    return fullString ?? 'IgnoredWhyNoSuchCommand';
  }
}

@immutable
class IgnoredWhyIdTaken extends IgnoredWhy {
  const IgnoredWhyIdTaken(
  ) : super();

  static IgnoredWhyIdTaken load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyIdTaken(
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

    return other is IgnoredWhyIdTaken;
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

    return fullString ?? 'IgnoredWhyIdTaken';
  }
}

@immutable
class IgnoredWhyTooMany extends IgnoredWhy {
  const IgnoredWhyTooMany(
  ) : super();

  static IgnoredWhyTooMany load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyTooMany(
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

    return other is IgnoredWhyTooMany;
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

    return fullString ?? 'IgnoredWhyTooMany';
  }
}

@immutable
class IgnoredWhyTooLong extends IgnoredWhy {
  const IgnoredWhyTooLong(
  ) : super();

  static IgnoredWhyTooLong load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyTooLong(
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

    return other is IgnoredWhyTooLong;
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

    return fullString ?? 'IgnoredWhyTooLong';
  }
}

@immutable
class IgnoredWhyDiscarded extends IgnoredWhy {
  const IgnoredWhyDiscarded(
  ) : super();

  static IgnoredWhyDiscarded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyDiscarded(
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

    return other is IgnoredWhyDiscarded;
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

    return fullString ?? 'IgnoredWhyDiscarded';
  }
}

@immutable
class IgnoredWhyNotDiscarded extends IgnoredWhy {
  const IgnoredWhyNotDiscarded(
  ) : super();

  static IgnoredWhyNotDiscarded load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyNotDiscarded(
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

    return other is IgnoredWhyNotDiscarded;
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

    return fullString ?? 'IgnoredWhyNotDiscarded';
  }
}

@immutable
class IgnoredWhyNotFinished extends IgnoredWhy {
  const IgnoredWhyNotFinished(
  ) : super();

  static IgnoredWhyNotFinished load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyNotFinished(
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

    return other is IgnoredWhyNotFinished;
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

    return fullString ?? 'IgnoredWhyNotFinished';
  }
}

@immutable
class IgnoredWhyAlreadyFinished extends IgnoredWhy {
  const IgnoredWhyAlreadyFinished(
  ) : super();

  static IgnoredWhyAlreadyFinished load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyAlreadyFinished(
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

    return other is IgnoredWhyAlreadyFinished;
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

    return fullString ?? 'IgnoredWhyAlreadyFinished';
  }
}

@immutable
class IgnoredWhyNothingLeft extends IgnoredWhy {
  const IgnoredWhyNothingLeft(
  ) : super();

  static IgnoredWhyNothingLeft load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyNothingLeft(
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

    return other is IgnoredWhyNothingLeft;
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

    return fullString ?? 'IgnoredWhyNothingLeft';
  }
}

@immutable
class IgnoredWhyAlreadyDone extends IgnoredWhy {
  const IgnoredWhyAlreadyDone(
  ) : super();

  static IgnoredWhyAlreadyDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyAlreadyDone(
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

    return other is IgnoredWhyAlreadyDone;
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

    return fullString ?? 'IgnoredWhyAlreadyDone';
  }
}

@immutable
class IgnoredWhyPlanned extends IgnoredWhy {
  const IgnoredWhyPlanned(
  ) : super();

  static IgnoredWhyPlanned load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyPlanned(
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

    return other is IgnoredWhyPlanned;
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

    return fullString ?? 'IgnoredWhyPlanned';
  }
}

@immutable
class IgnoredWhyNotDone extends IgnoredWhy {
  const IgnoredWhyNotDone(
  ) : super();

  static IgnoredWhyNotDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredWhyNotDone(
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

    return other is IgnoredWhyNotDone;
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

    return fullString ?? 'IgnoredWhyNotDone';
  }
}
