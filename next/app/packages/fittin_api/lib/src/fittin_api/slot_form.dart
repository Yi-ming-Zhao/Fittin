// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class SlotForm {
  const SlotForm({
    required this.exercise,
    required this.name,
    this.equipment,
    this.lift,
    this.track,
    required this.groups,
    this.restSeconds,
    required this.note,
    required this.rules,
    this.superset,
    this.tier,
  });

  static SlotForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SlotForm(
      exercise: deserializer.deserializeString(),
      name: EditText.deserialize(deserializer),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      lift: TraitHelpers.deserializeOptionStr(deserializer),
      track: TraitHelpers.deserializeOptionStr(deserializer),
      groups: TraitHelpers.deserializeVectorGroupForm(deserializer),
      restSeconds: TraitHelpers.deserializeOptionU32(deserializer),
      note: EditText.deserialize(deserializer),
      rules: TraitHelpers.deserializeVectorRuleForm(deserializer),
      superset: TraitHelpers.deserializeOptionStr(deserializer),
      tier: TraitHelpers.deserializeOptionStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static SlotForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = SlotForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String exercise;
  final EditText name;
  final EquipmentKind? equipment;
  final String? lift;
  final String? track;
  final List<GroupForm> groups;
  final int? restSeconds;
  final EditText note;
  final List<RuleForm> rules;
  final String? superset;
  final String? tier;

  SlotForm copyWith({
    String? exercise,
    EditText? name,
    EquipmentKind? Function()? equipment,
    String? Function()? lift,
    String? Function()? track,
    List<GroupForm>? groups,
    int? Function()? restSeconds,
    EditText? note,
    List<RuleForm>? rules,
    String? Function()? superset,
    String? Function()? tier,
  }) {
    return SlotForm(
      exercise: exercise ?? this.exercise,
      name: name ?? this.name,
      equipment: equipment == null ? this.equipment : equipment(),
      lift: lift == null ? this.lift : lift(),
      track: track == null ? this.track : track(),
      groups: groups ?? this.groups,
      restSeconds: restSeconds == null ? this.restSeconds : restSeconds(),
      note: note ?? this.note,
      rules: rules ?? this.rules,
      superset: superset == null ? this.superset : superset(),
      tier: tier == null ? this.tier : tier(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(exercise);
    name.serialize(serializer);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    TraitHelpers.serializeOptionStr(lift, serializer);
    TraitHelpers.serializeOptionStr(track, serializer);
    TraitHelpers.serializeVectorGroupForm(groups, serializer);
    TraitHelpers.serializeOptionU32(restSeconds, serializer);
    note.serialize(serializer);
    TraitHelpers.serializeVectorRuleForm(rules, serializer);
    TraitHelpers.serializeOptionStr(superset, serializer);
    TraitHelpers.serializeOptionStr(tier, serializer);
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

    return other is SlotForm &&
        exercise == other.exercise &&
        name == other.name &&
        equipment == other.equipment &&
        lift == other.lift &&
        track == other.track &&
        listEquals(groups, other.groups) &&
        restSeconds == other.restSeconds &&
        note == other.note &&
        listEquals(rules, other.rules) &&
        superset == other.superset &&
        tier == other.tier;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        name,
        equipment,
        lift,
        track,
        groups,
        restSeconds,
        note,
        rules,
        superset,
        tier,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'exercise: $exercise, '
          'name: $name, '
          'equipment: $equipment, '
          'lift: $lift, '
          'track: $track, '
          'groups: $groups, '
          'restSeconds: $restSeconds, '
          'note: $note, '
          'rules: $rules, '
          'superset: $superset, '
          'tier: $tier'
          ')';
      return true;
    }());

    return fullString ?? 'SlotForm';
  }
}
