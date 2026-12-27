// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FreeSuggestion {
  const FreeSuggestion({
    required this.work,
    required this.timed,
    this.equipment,
    required this.perHand,
    required this.lastTime,
    this.lastTimeAt,
  });

  static FreeSuggestion deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FreeSuggestion(
      work: FreeExercise.deserialize(deserializer),
      timed: deserializer.deserializeBool(),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      perHand: deserializer.deserializeBool(),
      lastTime: TraitHelpers.deserializeVectorDoneSet(deserializer),
      lastTimeAt: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FreeSuggestion bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FreeSuggestion.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final FreeExercise work;
  final bool timed;
  final EquipmentKind? equipment;
  final bool perHand;
  final List<DoneSet> lastTime;
  final double? lastTimeAt;

  FreeSuggestion copyWith({
    FreeExercise? work,
    bool? timed,
    EquipmentKind? Function()? equipment,
    bool? perHand,
    List<DoneSet>? lastTime,
    double? Function()? lastTimeAt,
  }) {
    return FreeSuggestion(
      work: work ?? this.work,
      timed: timed ?? this.timed,
      equipment: equipment == null ? this.equipment : equipment(),
      perHand: perHand ?? this.perHand,
      lastTime: lastTime ?? this.lastTime,
      lastTimeAt: lastTimeAt == null ? this.lastTimeAt : lastTimeAt(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    work.serialize(serializer);
    serializer.serializeBool(timed);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    serializer.serializeBool(perHand);
    TraitHelpers.serializeVectorDoneSet(lastTime, serializer);
    TraitHelpers.serializeOptionF64(lastTimeAt, serializer);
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

    return other is FreeSuggestion
      && work == other.work
      && timed == other.timed
      && equipment == other.equipment
      && perHand == other.perHand
      && listEquals(lastTime, other.lastTime)
      && lastTimeAt == other.lastTimeAt;
  }

  @override
  int get hashCode => Object.hash(
        work,
        timed,
        equipment,
        perHand,
        lastTime,
        lastTimeAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'work: $work, '
        'timed: $timed, '
        'equipment: $equipment, '
        'perHand: $perHand, '
        'lastTime: $lastTime, '
        'lastTimeAt: $lastTimeAt'
        ')';
      return true;
    }());

    return fullString ?? 'FreeSuggestion';
  }
}
