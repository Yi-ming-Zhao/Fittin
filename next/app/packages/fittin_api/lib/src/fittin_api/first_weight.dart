// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FirstWeight {
  const FirstWeight({
    required this.track,
    required this.exercise,
    this.equipment,
    required this.perHand,
    this.tier,
    this.reps,
    this.weight,
    required this.source,
  });

  static FirstWeight deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FirstWeight(
      track: deserializer.deserializeString(),
      exercise: ExerciseName.deserialize(deserializer),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      perHand: deserializer.deserializeBool(),
      tier: TraitHelpers.deserializeOptionStr(deserializer),
      reps: TraitHelpers.deserializeOptionReps(deserializer),
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      source: FirstWeightSource.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FirstWeight bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FirstWeight.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String track;
  final ExerciseName exercise;
  final EquipmentKind? equipment;
  final bool perHand;
  final String? tier;
  final Reps? reps;
  final Weight? weight;
  final FirstWeightSource source;

  FirstWeight copyWith({
    String? track,
    ExerciseName? exercise,
    EquipmentKind? Function()? equipment,
    bool? perHand,
    String? Function()? tier,
    Reps? Function()? reps,
    Weight? Function()? weight,
    FirstWeightSource? source,
  }) {
    return FirstWeight(
      track: track ?? this.track,
      exercise: exercise ?? this.exercise,
      equipment: equipment == null ? this.equipment : equipment(),
      perHand: perHand ?? this.perHand,
      tier: tier == null ? this.tier : tier(),
      reps: reps == null ? this.reps : reps(),
      weight: weight == null ? this.weight : weight(),
      source: source ?? this.source,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(track);
    exercise.serialize(serializer);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    serializer.serializeBool(perHand);
    TraitHelpers.serializeOptionStr(tier, serializer);
    TraitHelpers.serializeOptionReps(reps, serializer);
    TraitHelpers.serializeOptionWeight(weight, serializer);
    source.serialize(serializer);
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

    return other is FirstWeight &&
        track == other.track &&
        exercise == other.exercise &&
        equipment == other.equipment &&
        perHand == other.perHand &&
        tier == other.tier &&
        reps == other.reps &&
        weight == other.weight &&
        source == other.source;
  }

  @override
  int get hashCode => Object.hash(
        track,
        exercise,
        equipment,
        perHand,
        tier,
        reps,
        weight,
        source,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'track: $track, '
          'exercise: $exercise, '
          'equipment: $equipment, '
          'perHand: $perHand, '
          'tier: $tier, '
          'reps: $reps, '
          'weight: $weight, '
          'source: $source'
          ')';
      return true;
    }());

    return fullString ?? 'FirstWeight';
  }
}
