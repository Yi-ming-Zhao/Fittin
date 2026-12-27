// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ProgramFault {
  const ProgramFault();

  void serialize(BinarySerializer serializer);

  static ProgramFault deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ProgramFaultNoName.load(deserializer);
      case 1: return ProgramFaultSameId.load(deserializer);
      case 2: return ProgramFaultCount.load(deserializer);
      case 3: return ProgramFaultNoSuchLift.load(deserializer);
      case 4: return ProgramFaultNoSuchTrack.load(deserializer);
      case 5: return ProgramFaultNoSuchStage.load(deserializer);
      case 6: return ProgramFaultCircle.load(deserializer);
      case 7: return ProgramFaultNotAnOwnMax.load(deserializer);
      case 8: return ProgramFaultPercentNeedsLift.load(deserializer);
      case 9: return ProgramFaultWorkingWeightNeedsTrack.load(deserializer);
      case 10: return ProgramFaultRuleNeedsTrack.load(deserializer);
      case 11: return ProgramFaultBackOffNeedsTopSet.load(deserializer);
      case 12: return ProgramFaultNoSets.load(deserializer);
      case 13: return ProgramFaultRest.load(deserializer);
      case 14: return ProgramFaultMinutes.load(deserializer);
      case 15: return ProgramFaultLongTier.load(deserializer);
      case 16: return ProgramFaultTooManySets.load(deserializer);
      case 17: return ProgramFaultLonelySuperset.load(deserializer);
      case 18: return ProgramFaultSets.load(deserializer);
      case 19: return ProgramFaultReps.load(deserializer);
      case 20: return ProgramFaultSeconds.load(deserializer);
      case 21: return ProgramFaultRepRange.load(deserializer);
      case 22: return ProgramFaultBackOffNotLighter.load(deserializer);
      case 23: return ProgramFaultUntilNeedsRpe.load(deserializer);
      case 24: return ProgramFaultDrops.load(deserializer);
      case 25: return ProgramFaultDropNotLighter.load(deserializer);
      case 26: return ProgramFaultPercent.load(deserializer);
      case 27: return ProgramFaultWeight.load(deserializer);
      case 28: return ProgramFaultRpe.load(deserializer);
      default: throw Exception('Unknown variant index for ProgramFault: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ProgramFault bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramFault.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ProgramFaultNoName extends ProgramFault {
  const ProgramFaultNoName(
  ) : super();

  static ProgramFaultNoName load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultNoName(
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

    return other is ProgramFaultNoName;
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

    return fullString ?? 'ProgramFaultNoName';
  }
}

@immutable
class ProgramFaultSameId extends ProgramFault {
  const ProgramFaultSameId({
    required this.id,
  }) : super();

  static ProgramFaultSameId load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultSameId(
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String id;

  ProgramFaultSameId copyWith({
    String? id,
  }) {
    return ProgramFaultSameId(
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeString(id);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultSameId
      && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultSameId';
  }
}

@immutable
class ProgramFaultCount extends ProgramFault {
  const ProgramFaultCount({
    required this.part,
    required this.most,
  }) : super();

  static ProgramFaultCount load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultCount(
      part: ProgramPart.deserialize(deserializer),
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramPart part;
  final int most;

  ProgramFaultCount copyWith({
    ProgramPart? part,
    int? most,
  }) {
    return ProgramFaultCount(
      part: part ?? this.part,
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    part.serialize(serializer);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultCount
      && part == other.part
      && most == other.most;
  }

  @override
  int get hashCode => Object.hash(
        part,
        most,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'part: $part, '
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultCount';
  }
}

@immutable
class ProgramFaultNoSuchLift extends ProgramFault {
  const ProgramFaultNoSuchLift({
    required this.lift,
  }) : super();

  static ProgramFaultNoSuchLift load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultNoSuchLift(
      lift: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String lift;

  ProgramFaultNoSuchLift copyWith({
    String? lift,
  }) {
    return ProgramFaultNoSuchLift(
      lift: lift ?? this.lift,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(lift);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultNoSuchLift
      && lift == other.lift;
  }

  @override
  int get hashCode => lift.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'lift: $lift'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultNoSuchLift';
  }
}

@immutable
class ProgramFaultNoSuchTrack extends ProgramFault {
  const ProgramFaultNoSuchTrack({
    required this.track,
  }) : super();

  static ProgramFaultNoSuchTrack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultNoSuchTrack(
      track: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String track;

  ProgramFaultNoSuchTrack copyWith({
    String? track,
  }) {
    return ProgramFaultNoSuchTrack(
      track: track ?? this.track,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(track);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultNoSuchTrack
      && track == other.track;
  }

  @override
  int get hashCode => track.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'track: $track'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultNoSuchTrack';
  }
}

@immutable
class ProgramFaultNoSuchStage extends ProgramFault {
  const ProgramFaultNoSuchStage({
    required this.stage,
  }) : super();

  static ProgramFaultNoSuchStage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultNoSuchStage(
      stage: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String stage;

  ProgramFaultNoSuchStage copyWith({
    String? stage,
  }) {
    return ProgramFaultNoSuchStage(
      stage: stage ?? this.stage,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(stage);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultNoSuchStage
      && stage == other.stage;
  }

  @override
  int get hashCode => stage.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'stage: $stage'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultNoSuchStage';
  }
}

@immutable
class ProgramFaultCircle extends ProgramFault {
  const ProgramFaultCircle(
  ) : super();

  static ProgramFaultCircle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultCircle(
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

    return other is ProgramFaultCircle;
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

    return fullString ?? 'ProgramFaultCircle';
  }
}

@immutable
class ProgramFaultNotAnOwnMax extends ProgramFault {
  const ProgramFaultNotAnOwnMax({
    required this.lift,
  }) : super();

  static ProgramFaultNotAnOwnMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultNotAnOwnMax(
      lift: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String lift;

  ProgramFaultNotAnOwnMax copyWith({
    String? lift,
  }) {
    return ProgramFaultNotAnOwnMax(
      lift: lift ?? this.lift,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.serializeString(lift);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultNotAnOwnMax
      && lift == other.lift;
  }

  @override
  int get hashCode => lift.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'lift: $lift'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultNotAnOwnMax';
  }
}

@immutable
class ProgramFaultPercentNeedsLift extends ProgramFault {
  const ProgramFaultPercentNeedsLift(
  ) : super();

  static ProgramFaultPercentNeedsLift load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultPercentNeedsLift(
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

    return other is ProgramFaultPercentNeedsLift;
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

    return fullString ?? 'ProgramFaultPercentNeedsLift';
  }
}

@immutable
class ProgramFaultWorkingWeightNeedsTrack extends ProgramFault {
  const ProgramFaultWorkingWeightNeedsTrack(
  ) : super();

  static ProgramFaultWorkingWeightNeedsTrack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultWorkingWeightNeedsTrack(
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

    return other is ProgramFaultWorkingWeightNeedsTrack;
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

    return fullString ?? 'ProgramFaultWorkingWeightNeedsTrack';
  }
}

@immutable
class ProgramFaultRuleNeedsTrack extends ProgramFault {
  const ProgramFaultRuleNeedsTrack(
  ) : super();

  static ProgramFaultRuleNeedsTrack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultRuleNeedsTrack(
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

    return other is ProgramFaultRuleNeedsTrack;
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

    return fullString ?? 'ProgramFaultRuleNeedsTrack';
  }
}

@immutable
class ProgramFaultBackOffNeedsTopSet extends ProgramFault {
  const ProgramFaultBackOffNeedsTopSet(
  ) : super();

  static ProgramFaultBackOffNeedsTopSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultBackOffNeedsTopSet(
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

    return other is ProgramFaultBackOffNeedsTopSet;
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

    return fullString ?? 'ProgramFaultBackOffNeedsTopSet';
  }
}

@immutable
class ProgramFaultNoSets extends ProgramFault {
  const ProgramFaultNoSets(
  ) : super();

  static ProgramFaultNoSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultNoSets(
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

    return other is ProgramFaultNoSets;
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

    return fullString ?? 'ProgramFaultNoSets';
  }
}

@immutable
class ProgramFaultRest extends ProgramFault {
  const ProgramFaultRest({
    required this.most,
  }) : super();

  static ProgramFaultRest load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultRest(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultRest copyWith({
    int? most,
  }) {
    return ProgramFaultRest(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultRest
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultRest';
  }
}

@immutable
class ProgramFaultMinutes extends ProgramFault {
  const ProgramFaultMinutes({
    required this.most,
  }) : super();

  static ProgramFaultMinutes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultMinutes(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultMinutes copyWith({
    int? most,
  }) {
    return ProgramFaultMinutes(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultMinutes
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultMinutes';
  }
}

@immutable
class ProgramFaultLongTier extends ProgramFault {
  const ProgramFaultLongTier({
    required this.most,
  }) : super();

  static ProgramFaultLongTier load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultLongTier(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultLongTier copyWith({
    int? most,
  }) {
    return ProgramFaultLongTier(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(15);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultLongTier
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultLongTier';
  }
}

@immutable
class ProgramFaultTooManySets extends ProgramFault {
  const ProgramFaultTooManySets({
    required this.most,
  }) : super();

  static ProgramFaultTooManySets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultTooManySets(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultTooManySets copyWith({
    int? most,
  }) {
    return ProgramFaultTooManySets(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(16);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultTooManySets
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultTooManySets';
  }
}

@immutable
class ProgramFaultLonelySuperset extends ProgramFault {
  const ProgramFaultLonelySuperset({
    required this.label,
  }) : super();

  static ProgramFaultLonelySuperset load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultLonelySuperset(
      label: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String label;

  ProgramFaultLonelySuperset copyWith({
    String? label,
  }) {
    return ProgramFaultLonelySuperset(
      label: label ?? this.label,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(17);
    serializer.serializeString(label);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultLonelySuperset
      && label == other.label;
  }

  @override
  int get hashCode => label.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'label: $label'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultLonelySuperset';
  }
}

@immutable
class ProgramFaultSets extends ProgramFault {
  const ProgramFaultSets({
    required this.most,
  }) : super();

  static ProgramFaultSets load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultSets(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultSets copyWith({
    int? most,
  }) {
    return ProgramFaultSets(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(18);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultSets
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultSets';
  }
}

@immutable
class ProgramFaultReps extends ProgramFault {
  const ProgramFaultReps({
    required this.most,
  }) : super();

  static ProgramFaultReps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultReps(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultReps copyWith({
    int? most,
  }) {
    return ProgramFaultReps(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(19);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultReps
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultReps';
  }
}

@immutable
class ProgramFaultSeconds extends ProgramFault {
  const ProgramFaultSeconds({
    required this.most,
  }) : super();

  static ProgramFaultSeconds load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultSeconds(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultSeconds copyWith({
    int? most,
  }) {
    return ProgramFaultSeconds(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(20);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultSeconds
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultSeconds';
  }
}

@immutable
class ProgramFaultRepRange extends ProgramFault {
  const ProgramFaultRepRange(
  ) : super();

  static ProgramFaultRepRange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultRepRange(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(21);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultRepRange;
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

    return fullString ?? 'ProgramFaultRepRange';
  }
}

@immutable
class ProgramFaultBackOffNotLighter extends ProgramFault {
  const ProgramFaultBackOffNotLighter(
  ) : super();

  static ProgramFaultBackOffNotLighter load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultBackOffNotLighter(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(22);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultBackOffNotLighter;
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

    return fullString ?? 'ProgramFaultBackOffNotLighter';
  }
}

@immutable
class ProgramFaultUntilNeedsRpe extends ProgramFault {
  const ProgramFaultUntilNeedsRpe(
  ) : super();

  static ProgramFaultUntilNeedsRpe load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultUntilNeedsRpe(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(23);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultUntilNeedsRpe;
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

    return fullString ?? 'ProgramFaultUntilNeedsRpe';
  }
}

@immutable
class ProgramFaultDrops extends ProgramFault {
  const ProgramFaultDrops({
    required this.most,
  }) : super();

  static ProgramFaultDrops load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultDrops(
      most: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int most;

  ProgramFaultDrops copyWith({
    int? most,
  }) {
    return ProgramFaultDrops(
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(24);
    serializer.serializeUint32(most);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultDrops
      && most == other.most;
  }

  @override
  int get hashCode => most.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramFaultDrops';
  }
}

@immutable
class ProgramFaultDropNotLighter extends ProgramFault {
  const ProgramFaultDropNotLighter(
  ) : super();

  static ProgramFaultDropNotLighter load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultDropNotLighter(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(25);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultDropNotLighter;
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

    return fullString ?? 'ProgramFaultDropNotLighter';
  }
}

@immutable
class ProgramFaultPercent extends ProgramFault {
  const ProgramFaultPercent(
  ) : super();

  static ProgramFaultPercent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultPercent(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(26);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultPercent;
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

    return fullString ?? 'ProgramFaultPercent';
  }
}

@immutable
class ProgramFaultWeight extends ProgramFault {
  const ProgramFaultWeight(
  ) : super();

  static ProgramFaultWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultWeight(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(27);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultWeight;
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

    return fullString ?? 'ProgramFaultWeight';
  }
}

@immutable
class ProgramFaultRpe extends ProgramFault {
  const ProgramFaultRpe(
  ) : super();

  static ProgramFaultRpe load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramFaultRpe(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(28);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ProgramFaultRpe;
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

    return fullString ?? 'ProgramFaultRpe';
  }
}
