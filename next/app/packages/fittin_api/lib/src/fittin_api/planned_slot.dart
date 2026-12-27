// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlannedSlot {
  const PlannedSlot({
    required this.exercise,
    this.equipment,
    required this.perHand,
    this.tier,
    required this.hint,
    required this.sets,
    required this.lastTime,
    this.lastTimeAt,
    required this.lastTimeOtherDay,
  });

  static PlannedSlot deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlannedSlot(
      exercise: ExerciseName.deserialize(deserializer),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      perHand: deserializer.deserializeBool(),
      tier: TraitHelpers.deserializeOptionStr(deserializer),
      hint: deserializer.deserializeString(),
      sets: TraitHelpers.deserializeVectorPlannedSet(deserializer),
      lastTime: TraitHelpers.deserializeVectorDoneSet(deserializer),
      lastTimeAt: TraitHelpers.deserializeOptionF64(deserializer),
      lastTimeOtherDay: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlannedSlot bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlannedSlot.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final EquipmentKind? equipment;
  final bool perHand;
  final String? tier;
  final String hint;
  final List<PlannedSet> sets;
  final List<DoneSet> lastTime;
  final double? lastTimeAt;
  final bool lastTimeOtherDay;

  PlannedSlot copyWith({
    ExerciseName? exercise,
    EquipmentKind? Function()? equipment,
    bool? perHand,
    String? Function()? tier,
    String? hint,
    List<PlannedSet>? sets,
    List<DoneSet>? lastTime,
    double? Function()? lastTimeAt,
    bool? lastTimeOtherDay,
  }) {
    return PlannedSlot(
      exercise: exercise ?? this.exercise,
      equipment: equipment == null ? this.equipment : equipment(),
      perHand: perHand ?? this.perHand,
      tier: tier == null ? this.tier : tier(),
      hint: hint ?? this.hint,
      sets: sets ?? this.sets,
      lastTime: lastTime ?? this.lastTime,
      lastTimeAt: lastTimeAt == null ? this.lastTimeAt : lastTimeAt(),
      lastTimeOtherDay: lastTimeOtherDay ?? this.lastTimeOtherDay,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    serializer.serializeBool(perHand);
    TraitHelpers.serializeOptionStr(tier, serializer);
    serializer.serializeString(hint);
    TraitHelpers.serializeVectorPlannedSet(sets, serializer);
    TraitHelpers.serializeVectorDoneSet(lastTime, serializer);
    TraitHelpers.serializeOptionF64(lastTimeAt, serializer);
    serializer.serializeBool(lastTimeOtherDay);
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

    return other is PlannedSlot &&
        exercise == other.exercise &&
        equipment == other.equipment &&
        perHand == other.perHand &&
        tier == other.tier &&
        hint == other.hint &&
        listEquals(sets, other.sets) &&
        listEquals(lastTime, other.lastTime) &&
        lastTimeAt == other.lastTimeAt &&
        lastTimeOtherDay == other.lastTimeOtherDay;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        equipment,
        perHand,
        tier,
        hint,
        sets,
        lastTime,
        lastTimeAt,
        lastTimeOtherDay,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'equipment: $equipment, '
          'perHand: $perHand, '
          'tier: $tier, '
          'hint: $hint, '
          'sets: $sets, '
          'lastTime: $lastTime, '
          'lastTimeAt: $lastTimeAt, '
          'lastTimeOtherDay: $lastTimeOtherDay'
          ')';
      return true;
    }());

    return fullString ?? 'PlannedSlot';
  }
}
