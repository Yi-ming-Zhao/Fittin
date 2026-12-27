// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class SetView {
  const SetView({
    required this.id,
    required this.role,
    this.planned,
    this.backOff,
    this.aimWeight,
    this.aimFrom,
    this.aimReps,
    this.plates,
    this.done,
    this.doneAt,
    required this.drops,
    required this.observed,
    required this.skipped,
    this.e1rm,
    required this.note,
    required this.sameAfter,
    this.step,
    this.plateChanges,
  });

  static SetView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = SetView(
      id: deserializer.deserializeString(),
      role: Role.deserialize(deserializer),
      planned: TraitHelpers.deserializeOptionPlannedSet(deserializer),
      backOff: TraitHelpers.deserializeOptionF64(deserializer),
      aimWeight: TraitHelpers.deserializeOptionWeight(deserializer),
      aimFrom: TraitHelpers.deserializeOptionLoad(deserializer),
      aimReps: TraitHelpers.deserializeOptionU32(deserializer),
      plates: TraitHelpers.deserializeOptionPlates(deserializer),
      done: TraitHelpers.deserializeOptionDoneSet(deserializer),
      doneAt: TraitHelpers.deserializeOptionF64(deserializer),
      drops: TraitHelpers.deserializeVectorDropSet(deserializer),
      observed: Observed.deserialize(deserializer),
      skipped: deserializer.deserializeBool(),
      e1rm: TraitHelpers.deserializeOptionWeight(deserializer),
      note: deserializer.deserializeString(),
      sameAfter: TraitHelpers.deserializeVectorStr(deserializer),
      step: TraitHelpers.deserializeOptionWeight(deserializer),
      plateChanges: TraitHelpers.deserializeOptionVectorPlateChange(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static SetView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = SetView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final Role role;
  final PlannedSet? planned;
  final double? backOff;
  final Weight? aimWeight;
  final Load? aimFrom;
  final int? aimReps;
  final Plates? plates;
  final DoneSet? done;
  final double? doneAt;
  final List<DropSet> drops;
  final Observed observed;
  final bool skipped;
  final Weight? e1rm;
  final String note;
  final List<String> sameAfter;
  final Weight? step;
  final List<PlateChange>? plateChanges;

  SetView copyWith({
    String? id,
    Role? role,
    PlannedSet? Function()? planned,
    double? Function()? backOff,
    Weight? Function()? aimWeight,
    Load? Function()? aimFrom,
    int? Function()? aimReps,
    Plates? Function()? plates,
    DoneSet? Function()? done,
    double? Function()? doneAt,
    List<DropSet>? drops,
    Observed? observed,
    bool? skipped,
    Weight? Function()? e1rm,
    String? note,
    List<String>? sameAfter,
    Weight? Function()? step,
    List<PlateChange>? Function()? plateChanges,
  }) {
    return SetView(
      id: id ?? this.id,
      role: role ?? this.role,
      planned: planned == null ? this.planned : planned(),
      backOff: backOff == null ? this.backOff : backOff(),
      aimWeight: aimWeight == null ? this.aimWeight : aimWeight(),
      aimFrom: aimFrom == null ? this.aimFrom : aimFrom(),
      aimReps: aimReps == null ? this.aimReps : aimReps(),
      plates: plates == null ? this.plates : plates(),
      done: done == null ? this.done : done(),
      doneAt: doneAt == null ? this.doneAt : doneAt(),
      drops: drops ?? this.drops,
      observed: observed ?? this.observed,
      skipped: skipped ?? this.skipped,
      e1rm: e1rm == null ? this.e1rm : e1rm(),
      note: note ?? this.note,
      sameAfter: sameAfter ?? this.sameAfter,
      step: step == null ? this.step : step(),
      plateChanges: plateChanges == null ? this.plateChanges : plateChanges(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    role.serialize(serializer);
    TraitHelpers.serializeOptionPlannedSet(planned, serializer);
    TraitHelpers.serializeOptionF64(backOff, serializer);
    TraitHelpers.serializeOptionWeight(aimWeight, serializer);
    TraitHelpers.serializeOptionLoad(aimFrom, serializer);
    TraitHelpers.serializeOptionU32(aimReps, serializer);
    TraitHelpers.serializeOptionPlates(plates, serializer);
    TraitHelpers.serializeOptionDoneSet(done, serializer);
    TraitHelpers.serializeOptionF64(doneAt, serializer);
    TraitHelpers.serializeVectorDropSet(drops, serializer);
    observed.serialize(serializer);
    serializer.serializeBool(skipped);
    TraitHelpers.serializeOptionWeight(e1rm, serializer);
    serializer.serializeString(note);
    TraitHelpers.serializeVectorStr(sameAfter, serializer);
    TraitHelpers.serializeOptionWeight(step, serializer);
    TraitHelpers.serializeOptionVectorPlateChange(plateChanges, serializer);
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

    return other is SetView
      && id == other.id
      && role == other.role
      && planned == other.planned
      && backOff == other.backOff
      && aimWeight == other.aimWeight
      && aimFrom == other.aimFrom
      && aimReps == other.aimReps
      && plates == other.plates
      && done == other.done
      && doneAt == other.doneAt
      && listEquals(drops, other.drops)
      && observed == other.observed
      && skipped == other.skipped
      && e1rm == other.e1rm
      && note == other.note
      && listEquals(sameAfter, other.sameAfter)
      && step == other.step
      && listEquals(plateChanges, other.plateChanges);
  }

  @override
  int get hashCode => Object.hash(
        id,
        role,
        planned,
        backOff,
        aimWeight,
        aimFrom,
        aimReps,
        plates,
        done,
        doneAt,
        drops,
        observed,
        skipped,
        e1rm,
        note,
        sameAfter,
        step,
        plateChanges,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'role: $role, '
        'planned: $planned, '
        'backOff: $backOff, '
        'aimWeight: $aimWeight, '
        'aimFrom: $aimFrom, '
        'aimReps: $aimReps, '
        'plates: $plates, '
        'done: $done, '
        'doneAt: $doneAt, '
        'drops: $drops, '
        'observed: $observed, '
        'skipped: $skipped, '
        'e1rm: $e1rm, '
        'note: $note, '
        'sameAfter: $sameAfter, '
        'step: $step, '
        'plateChanges: $plateChanges'
        ')';
      return true;
    }());

    return fullString ?? 'SetView';
  }
}
