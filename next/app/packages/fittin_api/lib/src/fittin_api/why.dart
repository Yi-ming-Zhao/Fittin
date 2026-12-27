// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Why {
  const Why();

  void serialize(BinarySerializer serializer);

  static Why deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return WhyFixed.load(deserializer);
      case 1: return WhyPercentOfOneRepMax.load(deserializer);
      case 2: return WhyPercentOfTrainingMax.load(deserializer);
      case 3: return WhyRpe.load(deserializer);
      case 4: return WhyPercentOfTopSet.load(deserializer);
      case 5: return WhyStep.load(deserializer);
      case 6: return WhyPercentOfWorking.load(deserializer);
      case 7: return WhyEmptyBar.load(deserializer);
      case 8: return WhyWarmUp.load(deserializer);
      default: throw Exception('Unknown variant index for Why: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Why bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Why.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class WhyFixed extends Why {
  const WhyFixed(
  ) : super();

  static WhyFixed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyFixed(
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

    return other is WhyFixed;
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

    return fullString ?? 'WhyFixed';
  }
}

@immutable
class WhyPercentOfOneRepMax extends Why {
  const WhyPercentOfOneRepMax({
    required this.share,
    required this.max,
  }) : super();

  static WhyPercentOfOneRepMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyPercentOfOneRepMax(
      share: deserializer.deserializeFloat64(),
      max: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final Weight max;

  WhyPercentOfOneRepMax copyWith({
    double? share,
    Weight? max,
  }) {
    return WhyPercentOfOneRepMax(
      share: share ?? this.share,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.serializeFloat64(share);
    max.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is WhyPercentOfOneRepMax
      && share == other.share
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        share,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'share: $share, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'WhyPercentOfOneRepMax';
  }
}

@immutable
class WhyPercentOfTrainingMax extends Why {
  const WhyPercentOfTrainingMax({
    required this.share,
    required this.max,
  }) : super();

  static WhyPercentOfTrainingMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyPercentOfTrainingMax(
      share: deserializer.deserializeFloat64(),
      max: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final Weight max;

  WhyPercentOfTrainingMax copyWith({
    double? share,
    Weight? max,
  }) {
    return WhyPercentOfTrainingMax(
      share: share ?? this.share,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeFloat64(share);
    max.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is WhyPercentOfTrainingMax
      && share == other.share
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        share,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'share: $share, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'WhyPercentOfTrainingMax';
  }
}

@immutable
class WhyRpe extends Why {
  const WhyRpe({
    required this.reps,
    required this.rpe,
    required this.share,
    required this.max,
  }) : super();

  static WhyRpe load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyRpe(
      reps: deserializer.deserializeUint32(),
      rpe: deserializer.deserializeFloat64(),
      share: deserializer.deserializeFloat64(),
      max: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final int reps;
  final double rpe;
  final double share;
  final Weight max;

  WhyRpe copyWith({
    int? reps,
    double? rpe,
    double? share,
    Weight? max,
  }) {
    return WhyRpe(
      reps: reps ?? this.reps,
      rpe: rpe ?? this.rpe,
      share: share ?? this.share,
      max: max ?? this.max,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeUint32(reps);
    serializer.serializeFloat64(rpe);
    serializer.serializeFloat64(share);
    max.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is WhyRpe
      && reps == other.reps
      && rpe == other.rpe
      && share == other.share
      && max == other.max;
  }

  @override
  int get hashCode => Object.hash(
        reps,
        rpe,
        share,
        max,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'reps: $reps, '
        'rpe: $rpe, '
        'share: $share, '
        'max: $max'
        ')';
      return true;
    }());

    return fullString ?? 'WhyRpe';
  }
}

@immutable
class WhyPercentOfTopSet extends Why {
  const WhyPercentOfTopSet({
    required this.share,
    required this.topSet,
    this.rpe,
  }) : super();

  static WhyPercentOfTopSet load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyPercentOfTopSet(
      share: deserializer.deserializeFloat64(),
      topSet: Weight.deserialize(deserializer),
      rpe: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final Weight topSet;
  final double? rpe;

  WhyPercentOfTopSet copyWith({
    double? share,
    Weight? topSet,
    double? Function()? rpe,
  }) {
    return WhyPercentOfTopSet(
      share: share ?? this.share,
      topSet: topSet ?? this.topSet,
      rpe: rpe == null ? this.rpe : rpe(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeFloat64(share);
    topSet.serialize(serializer);
    TraitHelpers.serializeOptionF64(rpe, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is WhyPercentOfTopSet
      && share == other.share
      && topSet == other.topSet
      && rpe == other.rpe;
  }

  @override
  int get hashCode => Object.hash(
        share,
        topSet,
        rpe,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'share: $share, '
        'topSet: $topSet, '
        'rpe: $rpe'
        ')';
      return true;
    }());

    return fullString ?? 'WhyPercentOfTopSet';
  }
}

@immutable
class WhyStep extends Why {
  const WhyStep({
    required this.last,
    required this.by,
    required this.heavier,
  }) : super();

  static WhyStep load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyStep(
      last: Weight.deserialize(deserializer),
      by: Weight.deserialize(deserializer),
      heavier: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight last;
  final Weight by;
  final bool heavier;

  WhyStep copyWith({
    Weight? last,
    Weight? by,
    bool? heavier,
  }) {
    return WhyStep(
      last: last ?? this.last,
      by: by ?? this.by,
      heavier: heavier ?? this.heavier,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    last.serialize(serializer);
    by.serialize(serializer);
    serializer.serializeBool(heavier);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is WhyStep
      && last == other.last
      && by == other.by
      && heavier == other.heavier;
  }

  @override
  int get hashCode => Object.hash(
        last,
        by,
        heavier,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'last: $last, '
        'by: $by, '
        'heavier: $heavier'
        ')';
      return true;
    }());

    return fullString ?? 'WhyStep';
  }
}

@immutable
class WhyPercentOfWorking extends Why {
  const WhyPercentOfWorking({
    required this.share,
    required this.working,
  }) : super();

  static WhyPercentOfWorking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyPercentOfWorking(
      share: deserializer.deserializeFloat64(),
      working: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final Weight working;

  WhyPercentOfWorking copyWith({
    double? share,
    Weight? working,
  }) {
    return WhyPercentOfWorking(
      share: share ?? this.share,
      working: working ?? this.working,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.serializeFloat64(share);
    working.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is WhyPercentOfWorking
      && share == other.share
      && working == other.working;
  }

  @override
  int get hashCode => Object.hash(
        share,
        working,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'share: $share, '
        'working: $working'
        ')';
      return true;
    }());

    return fullString ?? 'WhyPercentOfWorking';
  }
}

@immutable
class WhyEmptyBar extends Why {
  const WhyEmptyBar(
  ) : super();

  static WhyEmptyBar load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyEmptyBar(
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

    return other is WhyEmptyBar;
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

    return fullString ?? 'WhyEmptyBar';
  }
}

@immutable
class WhyWarmUp extends Why {
  const WhyWarmUp({
    required this.share,
    required this.work,
  }) : super();

  static WhyWarmUp load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WhyWarmUp(
      share: deserializer.deserializeFloat64(),
      work: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double share;
  final Weight work;

  WhyWarmUp copyWith({
    double? share,
    Weight? work,
  }) {
    return WhyWarmUp(
      share: share ?? this.share,
      work: work ?? this.work,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeFloat64(share);
    work.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is WhyWarmUp
      && share == other.share
      && work == other.work;
  }

  @override
  int get hashCode => Object.hash(
        share,
        work,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'share: $share, '
        'work: $work'
        ')';
      return true;
    }());

    return fullString ?? 'WhyWarmUp';
  }
}
