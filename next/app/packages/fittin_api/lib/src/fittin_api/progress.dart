// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Progress {
  const Progress({
    required this.lifts,
    required this.others,
    this.estimatedTotal,
    this.liftedTotal,
    required this.milestones,
    required this.unread,
    required this.overview,
  });

  static Progress deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Progress(
      lifts: TraitHelpers.deserializeVectorLiftProgress(deserializer),
      others: TraitHelpers.deserializeVectorLiftProgress(deserializer),
      estimatedTotal: TraitHelpers.deserializeOptionTotal(deserializer),
      liftedTotal: TraitHelpers.deserializeOptionTotal(deserializer),
      milestones: TraitHelpers.deserializeVectorMilestone(deserializer),
      unread: deserializer.deserializeUint32(),
      overview: Overview.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Progress bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Progress.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<LiftProgress> lifts;
  final List<LiftProgress> others;
  final Total? estimatedTotal;
  final Total? liftedTotal;
  final List<Milestone> milestones;
  final int unread;
  final Overview overview;

  Progress copyWith({
    List<LiftProgress>? lifts,
    List<LiftProgress>? others,
    Total? Function()? estimatedTotal,
    Total? Function()? liftedTotal,
    List<Milestone>? milestones,
    int? unread,
    Overview? overview,
  }) {
    return Progress(
      lifts: lifts ?? this.lifts,
      others: others ?? this.others,
      estimatedTotal: estimatedTotal == null ? this.estimatedTotal : estimatedTotal(),
      liftedTotal: liftedTotal == null ? this.liftedTotal : liftedTotal(),
      milestones: milestones ?? this.milestones,
      unread: unread ?? this.unread,
      overview: overview ?? this.overview,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorLiftProgress(lifts, serializer);
    TraitHelpers.serializeVectorLiftProgress(others, serializer);
    TraitHelpers.serializeOptionTotal(estimatedTotal, serializer);
    TraitHelpers.serializeOptionTotal(liftedTotal, serializer);
    TraitHelpers.serializeVectorMilestone(milestones, serializer);
    serializer.serializeUint32(unread);
    overview.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is Progress &&
        listEquals(lifts, other.lifts) &&
        listEquals(others, other.others) &&
        estimatedTotal == other.estimatedTotal &&
        liftedTotal == other.liftedTotal &&
        listEquals(milestones, other.milestones) &&
        unread == other.unread &&
        overview == other.overview;
  }

  @override
  int get hashCode => Object.hash(
        lifts,
        others,
        estimatedTotal,
        liftedTotal,
        milestones,
        unread,
        overview,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lifts: $lifts, '
          'others: $others, '
          'estimatedTotal: $estimatedTotal, '
          'liftedTotal: $liftedTotal, '
          'milestones: $milestones, '
          'unread: $unread, '
          'overview: $overview'
          ')';
      return true;
    }());

    return fullString ?? 'Progress';
  }
}
