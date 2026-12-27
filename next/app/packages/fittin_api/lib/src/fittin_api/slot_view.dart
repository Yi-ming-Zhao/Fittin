// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class SlotView {
  const SlotView({
    required this.exercise,
    this.equipment,
    required this.perHand,
    this.tier,
    this.restSeconds,
    required this.note,
    this.superset,
    this.track,
    this.stage,
    required this.groups,
    required this.rules,
  });

  static SlotView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SlotView(
      exercise: ExerciseName.deserialize(deserializer),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      perHand: deserializer.deserializeBool(),
      tier: TraitHelpers.deserializeOptionStr(deserializer),
      restSeconds: TraitHelpers.deserializeOptionU32(deserializer),
      note: deserializer.deserializeString(),
      superset: TraitHelpers.deserializeOptionStr(deserializer),
      track: TraitHelpers.deserializeOptionStr(deserializer),
      stage: TraitHelpers.deserializeOptionStr(deserializer),
      groups: TraitHelpers.deserializeVectorGroupView(deserializer),
      rules: TraitHelpers.deserializeVectorRuleView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static SlotView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = SlotView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final EquipmentKind? equipment;
  final bool perHand;
  final String? tier;
  final int? restSeconds;
  final String note;
  final String? superset;
  final String? track;
  final String? stage;
  final List<GroupView> groups;
  final List<RuleView> rules;

  SlotView copyWith({
    ExerciseName? exercise,
    EquipmentKind? Function()? equipment,
    bool? perHand,
    String? Function()? tier,
    int? Function()? restSeconds,
    String? note,
    String? Function()? superset,
    String? Function()? track,
    String? Function()? stage,
    List<GroupView>? groups,
    List<RuleView>? rules,
  }) {
    return SlotView(
      exercise: exercise ?? this.exercise,
      equipment: equipment == null ? this.equipment : equipment(),
      perHand: perHand ?? this.perHand,
      tier: tier == null ? this.tier : tier(),
      restSeconds: restSeconds == null ? this.restSeconds : restSeconds(),
      note: note ?? this.note,
      superset: superset == null ? this.superset : superset(),
      track: track == null ? this.track : track(),
      stage: stage == null ? this.stage : stage(),
      groups: groups ?? this.groups,
      rules: rules ?? this.rules,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    serializer.serializeBool(perHand);
    TraitHelpers.serializeOptionStr(tier, serializer);
    TraitHelpers.serializeOptionU32(restSeconds, serializer);
    serializer.serializeString(note);
    TraitHelpers.serializeOptionStr(superset, serializer);
    TraitHelpers.serializeOptionStr(track, serializer);
    TraitHelpers.serializeOptionStr(stage, serializer);
    TraitHelpers.serializeVectorGroupView(groups, serializer);
    TraitHelpers.serializeVectorRuleView(rules, serializer);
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

    return other is SlotView &&
        exercise == other.exercise &&
        equipment == other.equipment &&
        perHand == other.perHand &&
        tier == other.tier &&
        restSeconds == other.restSeconds &&
        note == other.note &&
        superset == other.superset &&
        track == other.track &&
        stage == other.stage &&
        listEquals(groups, other.groups) &&
        listEquals(rules, other.rules);
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        equipment,
        perHand,
        tier,
        restSeconds,
        note,
        superset,
        track,
        stage,
        groups,
        rules,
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
          'restSeconds: $restSeconds, '
          'note: $note, '
          'superset: $superset, '
          'track: $track, '
          'stage: $stage, '
          'groups: $groups, '
          'rules: $rules'
          ')';
      return true;
    }());

    return fullString ?? 'SlotView';
  }
}
