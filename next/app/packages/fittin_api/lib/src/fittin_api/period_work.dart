// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PeriodWork {
  const PeriodWork({
    required this.first,
    required this.last,
    required this.workouts,
    required this.workSets,
    required this.ratedSets,
    required this.hardSets,
    required this.volume,
    required this.sets,
  });

  static PeriodWork deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PeriodWork(
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      workouts: deserializer.deserializeUint32(),
      workSets: deserializer.deserializeUint32(),
      ratedSets: deserializer.deserializeUint32(),
      hardSets: deserializer.deserializeUint32(),
      volume: Weight.deserialize(deserializer),
      sets: TraitHelpers.deserializeVectorReviewedSet(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PeriodWork bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PeriodWork.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date first;
  final Date last;
  final int workouts;
  final int workSets;
  final int ratedSets;
  final int hardSets;
  final Weight volume;
  final List<ReviewedSet> sets;

  PeriodWork copyWith({
    Date? first,
    Date? last,
    int? workouts,
    int? workSets,
    int? ratedSets,
    int? hardSets,
    Weight? volume,
    List<ReviewedSet>? sets,
  }) {
    return PeriodWork(
      first: first ?? this.first,
      last: last ?? this.last,
      workouts: workouts ?? this.workouts,
      workSets: workSets ?? this.workSets,
      ratedSets: ratedSets ?? this.ratedSets,
      hardSets: hardSets ?? this.hardSets,
      volume: volume ?? this.volume,
      sets: sets ?? this.sets,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    first.serialize(serializer);
    last.serialize(serializer);
    serializer.serializeUint32(workouts);
    serializer.serializeUint32(workSets);
    serializer.serializeUint32(ratedSets);
    serializer.serializeUint32(hardSets);
    volume.serialize(serializer);
    TraitHelpers.serializeVectorReviewedSet(sets, serializer);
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

    return other is PeriodWork
      && first == other.first
      && last == other.last
      && workouts == other.workouts
      && workSets == other.workSets
      && ratedSets == other.ratedSets
      && hardSets == other.hardSets
      && volume == other.volume
      && listEquals(sets, other.sets);
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        workouts,
        workSets,
        ratedSets,
        hardSets,
        volume,
        sets,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'first: $first, '
        'last: $last, '
        'workouts: $workouts, '
        'workSets: $workSets, '
        'ratedSets: $ratedSets, '
        'hardSets: $hardSets, '
        'volume: $volume, '
        'sets: $sets'
        ')';
      return true;
    }());

    return fullString ?? 'PeriodWork';
  }
}
