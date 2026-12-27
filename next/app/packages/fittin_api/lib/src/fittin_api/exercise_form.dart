// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseForm {
  const ExerciseForm({
    required this.nameEn,
    required this.nameZh,
    required this.movement,
    required this.equipment,
    required this.load,
    required this.step,
    required this.primary,
    required this.secondary,
    required this.laterality,
    required this.grip,
    required this.position,
    required this.measurement,
    required this.techniques,
    this.variation,
    required this.tags,
  });

  static ExerciseForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseForm(
      nameEn: deserializer.deserializeString(),
      nameZh: deserializer.deserializeString(),
      movement: Movement.deserialize(deserializer),
      equipment: EquipmentKind.deserialize(deserializer),
      load: LoadMeaning.deserialize(deserializer),
      step: Weight.deserialize(deserializer),
      primary: TraitHelpers.deserializeVectorMuscle(deserializer),
      secondary: TraitHelpers.deserializeVectorMuscle(deserializer),
      laterality: Laterality.deserialize(deserializer),
      grip: Grip.deserialize(deserializer),
      position: Position.deserialize(deserializer),
      measurement: Measurement.deserialize(deserializer),
      techniques: TraitHelpers.deserializeVectorTechnique(deserializer),
      variation: TraitHelpers.deserializeOptionVariation(deserializer),
      tags: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String nameEn;
  final String nameZh;
  final Movement movement;
  final EquipmentKind equipment;
  final LoadMeaning load;
  final Weight step;
  final List<Muscle> primary;
  final List<Muscle> secondary;
  final Laterality laterality;
  final Grip grip;
  final Position position;
  final Measurement measurement;
  final List<Technique> techniques;
  final Variation? variation;
  final List<String> tags;

  ExerciseForm copyWith({
    String? nameEn,
    String? nameZh,
    Movement? movement,
    EquipmentKind? equipment,
    LoadMeaning? load,
    Weight? step,
    List<Muscle>? primary,
    List<Muscle>? secondary,
    Laterality? laterality,
    Grip? grip,
    Position? position,
    Measurement? measurement,
    List<Technique>? techniques,
    Variation? Function()? variation,
    List<String>? tags,
  }) {
    return ExerciseForm(
      nameEn: nameEn ?? this.nameEn,
      nameZh: nameZh ?? this.nameZh,
      movement: movement ?? this.movement,
      equipment: equipment ?? this.equipment,
      load: load ?? this.load,
      step: step ?? this.step,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      laterality: laterality ?? this.laterality,
      grip: grip ?? this.grip,
      position: position ?? this.position,
      measurement: measurement ?? this.measurement,
      techniques: techniques ?? this.techniques,
      variation: variation == null ? this.variation : variation(),
      tags: tags ?? this.tags,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(nameEn);
    serializer.serializeString(nameZh);
    movement.serialize(serializer);
    equipment.serialize(serializer);
    load.serialize(serializer);
    step.serialize(serializer);
    TraitHelpers.serializeVectorMuscle(primary, serializer);
    TraitHelpers.serializeVectorMuscle(secondary, serializer);
    laterality.serialize(serializer);
    grip.serialize(serializer);
    position.serialize(serializer);
    measurement.serialize(serializer);
    TraitHelpers.serializeVectorTechnique(techniques, serializer);
    TraitHelpers.serializeOptionVariation(variation, serializer);
    TraitHelpers.serializeVectorStr(tags, serializer);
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

    return other is ExerciseForm &&
        nameEn == other.nameEn &&
        nameZh == other.nameZh &&
        movement == other.movement &&
        equipment == other.equipment &&
        load == other.load &&
        step == other.step &&
        listEquals(primary, other.primary) &&
        listEquals(secondary, other.secondary) &&
        laterality == other.laterality &&
        grip == other.grip &&
        position == other.position &&
        measurement == other.measurement &&
        listEquals(techniques, other.techniques) &&
        variation == other.variation &&
        listEquals(tags, other.tags);
  }

  @override
  int get hashCode => Object.hash(
        nameEn,
        nameZh,
        movement,
        equipment,
        load,
        step,
        primary,
        secondary,
        laterality,
        grip,
        position,
        measurement,
        techniques,
        variation,
        tags,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'nameEn: $nameEn, '
          'nameZh: $nameZh, '
          'movement: $movement, '
          'equipment: $equipment, '
          'load: $load, '
          'step: $step, '
          'primary: $primary, '
          'secondary: $secondary, '
          'laterality: $laterality, '
          'grip: $grip, '
          'position: $position, '
          'measurement: $measurement, '
          'techniques: $techniques, '
          'variation: $variation, '
          'tags: $tags'
          ')';
      return true;
    }());

    return fullString ?? 'ExerciseForm';
  }
}
