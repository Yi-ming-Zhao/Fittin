// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class EntryView {
  const EntryView({
    required this.id,
    required this.exercise,
    this.equipment,
    required this.perHand,
    this.tier,
    required this.planned,
    this.swappedFrom,
    this.superset,
    this.restSeconds,
    required this.hint,
    required this.skipped,
    required this.note,
    required this.sets,
    required this.lastTime,
    this.lastTimeAt,
    required this.lastTimeOtherDay,
    this.ownRest,
    this.setsNext,
    required this.setup,
  });

  static EntryView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EntryView(
      id: deserializer.deserializeString(),
      exercise: ExerciseName.deserialize(deserializer),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      perHand: deserializer.deserializeBool(),
      tier: TraitHelpers.deserializeOptionStr(deserializer),
      planned: deserializer.deserializeBool(),
      swappedFrom: TraitHelpers.deserializeOptionExerciseName(deserializer),
      superset: TraitHelpers.deserializeOptionStr(deserializer),
      restSeconds: TraitHelpers.deserializeOptionU32(deserializer),
      hint: deserializer.deserializeString(),
      skipped: deserializer.deserializeBool(),
      note: deserializer.deserializeString(),
      sets: TraitHelpers.deserializeVectorSetView(deserializer),
      lastTime: TraitHelpers.deserializeVectorDoneSet(deserializer),
      lastTimeAt: TraitHelpers.deserializeOptionF64(deserializer),
      lastTimeOtherDay: deserializer.deserializeBool(),
      ownRest: TraitHelpers.deserializeOptionU32(deserializer),
      setsNext: TraitHelpers.deserializeOptionF64(deserializer),
      setup: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static EntryView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = EntryView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final ExerciseName exercise;
  final EquipmentKind? equipment;
  final bool perHand;
  final String? tier;
  final bool planned;
  final ExerciseName? swappedFrom;
  final String? superset;
  final int? restSeconds;
  final String hint;
  final bool skipped;
  final String note;
  final List<SetView> sets;
  final List<DoneSet> lastTime;
  final double? lastTimeAt;
  final bool lastTimeOtherDay;
  final int? ownRest;
  final double? setsNext;
  final String setup;

  EntryView copyWith({
    String? id,
    ExerciseName? exercise,
    EquipmentKind? Function()? equipment,
    bool? perHand,
    String? Function()? tier,
    bool? planned,
    ExerciseName? Function()? swappedFrom,
    String? Function()? superset,
    int? Function()? restSeconds,
    String? hint,
    bool? skipped,
    String? note,
    List<SetView>? sets,
    List<DoneSet>? lastTime,
    double? Function()? lastTimeAt,
    bool? lastTimeOtherDay,
    int? Function()? ownRest,
    double? Function()? setsNext,
    String? setup,
  }) {
    return EntryView(
      id: id ?? this.id,
      exercise: exercise ?? this.exercise,
      equipment: equipment == null ? this.equipment : equipment(),
      perHand: perHand ?? this.perHand,
      tier: tier == null ? this.tier : tier(),
      planned: planned ?? this.planned,
      swappedFrom: swappedFrom == null ? this.swappedFrom : swappedFrom(),
      superset: superset == null ? this.superset : superset(),
      restSeconds: restSeconds == null ? this.restSeconds : restSeconds(),
      hint: hint ?? this.hint,
      skipped: skipped ?? this.skipped,
      note: note ?? this.note,
      sets: sets ?? this.sets,
      lastTime: lastTime ?? this.lastTime,
      lastTimeAt: lastTimeAt == null ? this.lastTimeAt : lastTimeAt(),
      lastTimeOtherDay: lastTimeOtherDay ?? this.lastTimeOtherDay,
      ownRest: ownRest == null ? this.ownRest : ownRest(),
      setsNext: setsNext == null ? this.setsNext : setsNext(),
      setup: setup ?? this.setup,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    exercise.serialize(serializer);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    serializer.serializeBool(perHand);
    TraitHelpers.serializeOptionStr(tier, serializer);
    serializer.serializeBool(planned);
    TraitHelpers.serializeOptionExerciseName(swappedFrom, serializer);
    TraitHelpers.serializeOptionStr(superset, serializer);
    TraitHelpers.serializeOptionU32(restSeconds, serializer);
    serializer.serializeString(hint);
    serializer.serializeBool(skipped);
    serializer.serializeString(note);
    TraitHelpers.serializeVectorSetView(sets, serializer);
    TraitHelpers.serializeVectorDoneSet(lastTime, serializer);
    TraitHelpers.serializeOptionF64(lastTimeAt, serializer);
    serializer.serializeBool(lastTimeOtherDay);
    TraitHelpers.serializeOptionU32(ownRest, serializer);
    TraitHelpers.serializeOptionF64(setsNext, serializer);
    serializer.serializeString(setup);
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

    return other is EntryView
      && id == other.id
      && exercise == other.exercise
      && equipment == other.equipment
      && perHand == other.perHand
      && tier == other.tier
      && planned == other.planned
      && swappedFrom == other.swappedFrom
      && superset == other.superset
      && restSeconds == other.restSeconds
      && hint == other.hint
      && skipped == other.skipped
      && note == other.note
      && listEquals(sets, other.sets)
      && listEquals(lastTime, other.lastTime)
      && lastTimeAt == other.lastTimeAt
      && lastTimeOtherDay == other.lastTimeOtherDay
      && ownRest == other.ownRest
      && setsNext == other.setsNext
      && setup == other.setup;
  }

  @override
  int get hashCode => Object.hash(
        id,
        exercise,
        equipment,
        perHand,
        tier,
        planned,
        swappedFrom,
        superset,
        restSeconds,
        hint,
        skipped,
        note,
        sets,
        lastTime,
        lastTimeAt,
        lastTimeOtherDay,
        ownRest,
        setsNext,
        setup,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'exercise: $exercise, '
        'equipment: $equipment, '
        'perHand: $perHand, '
        'tier: $tier, '
        'planned: $planned, '
        'swappedFrom: $swappedFrom, '
        'superset: $superset, '
        'restSeconds: $restSeconds, '
        'hint: $hint, '
        'skipped: $skipped, '
        'note: $note, '
        'sets: $sets, '
        'lastTime: $lastTime, '
        'lastTimeAt: $lastTimeAt, '
        'lastTimeOtherDay: $lastTimeOtherDay, '
        'ownRest: $ownRest, '
        'setsNext: $setsNext, '
        'setup: $setup'
        ')';
      return true;
    }());

    return fullString ?? 'EntryView';
  }
}
