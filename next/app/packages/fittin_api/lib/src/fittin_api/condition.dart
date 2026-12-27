// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Condition {
  const Condition();

  void serialize(BinarySerializer serializer);

  static Condition deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ConditionAllSetsDone.load(deserializer);
      case 1:
        return ConditionAnySetMissed.load(deserializer);
      case 2:
        return ConditionTopOfRange.load(deserializer);
      case 3:
        return ConditionLastSetReps.load(deserializer);
      case 4:
        return ConditionRpeAtMost.load(deserializer);
      case 5:
        return ConditionRpeAsPlanned.load(deserializer);
      case 6:
        return ConditionTotalRepsDone.load(deserializer);
      case 7:
        return ConditionAlways.load(deserializer);
      default:
        throw Exception('Unknown variant index for Condition: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Condition bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Condition.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ConditionAllSetsDone extends Condition {
  const ConditionAllSetsDone() : super();

  static ConditionAllSetsDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionAllSetsDone();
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

    return other is ConditionAllSetsDone;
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

    return fullString ?? 'ConditionAllSetsDone';
  }
}

@immutable
class ConditionAnySetMissed extends Condition {
  const ConditionAnySetMissed() : super();

  static ConditionAnySetMissed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionAnySetMissed();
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

    return other is ConditionAnySetMissed;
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

    return fullString ?? 'ConditionAnySetMissed';
  }
}

@immutable
class ConditionTopOfRange extends Condition {
  const ConditionTopOfRange() : super();

  static ConditionTopOfRange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionTopOfRange();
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

    return other is ConditionTopOfRange;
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

    return fullString ?? 'ConditionTopOfRange';
  }
}

@immutable
class ConditionLastSetReps extends Condition {
  const ConditionLastSetReps({
    required this.atLeast,
  }) : super();

  static ConditionLastSetReps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionLastSetReps(
      atLeast: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int atLeast;

  ConditionLastSetReps copyWith({
    int? atLeast,
  }) {
    return ConditionLastSetReps(
      atLeast: atLeast ?? this.atLeast,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeUint32(atLeast);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConditionLastSetReps && atLeast == other.atLeast;
  }

  @override
  int get hashCode => atLeast.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'atLeast: $atLeast'
          ')';
      return true;
    }());

    return fullString ?? 'ConditionLastSetReps';
  }
}

@immutable
class ConditionRpeAtMost extends Condition {
  const ConditionRpeAtMost({
    required this.rpe,
  }) : super();

  static ConditionRpeAtMost load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionRpeAtMost(
      rpe: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double rpe;

  ConditionRpeAtMost copyWith({
    double? rpe,
  }) {
    return ConditionRpeAtMost(
      rpe: rpe ?? this.rpe,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeFloat64(rpe);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ConditionRpeAtMost && rpe == other.rpe;
  }

  @override
  int get hashCode => rpe.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'rpe: $rpe'
          ')';
      return true;
    }());

    return fullString ?? 'ConditionRpeAtMost';
  }
}

@immutable
class ConditionRpeAsPlanned extends Condition {
  const ConditionRpeAsPlanned() : super();

  static ConditionRpeAsPlanned load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionRpeAsPlanned();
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

    return other is ConditionRpeAsPlanned;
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

    return fullString ?? 'ConditionRpeAsPlanned';
  }
}

@immutable
class ConditionTotalRepsDone extends Condition {
  const ConditionTotalRepsDone() : super();

  static ConditionTotalRepsDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionTotalRepsDone();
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

    return other is ConditionTotalRepsDone;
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

    return fullString ?? 'ConditionTotalRepsDone';
  }
}

@immutable
class ConditionAlways extends Condition {
  const ConditionAlways() : super();

  static ConditionAlways load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConditionAlways();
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

    return other is ConditionAlways;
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

    return fullString ?? 'ConditionAlways';
  }
}
