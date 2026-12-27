// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseCard {
  const ExerciseCard({
    required this.id,
    required this.name,
    required this.fullName,
    this.equipment,
    required this.perHand,
    required this.muscles,
    required this.measurement,
    required this.own,
    this.lastAt,
  });

  static ExerciseCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseCard(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      fullName: deserializer.deserializeString(),
      equipment: TraitHelpers.deserializeOptionEquipmentKind(deserializer),
      perHand: deserializer.deserializeBool(),
      muscles: TraitHelpers.deserializeVectorMuscle(deserializer),
      measurement: Measurement.deserialize(deserializer),
      own: deserializer.deserializeBool(),
      lastAt: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final String fullName;
  final EquipmentKind? equipment;
  final bool perHand;
  final List<Muscle> muscles;
  final Measurement measurement;
  final bool own;
  final double? lastAt;

  ExerciseCard copyWith({
    String? id,
    String? name,
    String? fullName,
    EquipmentKind? Function()? equipment,
    bool? perHand,
    List<Muscle>? muscles,
    Measurement? measurement,
    bool? own,
    double? Function()? lastAt,
  }) {
    return ExerciseCard(
      id: id ?? this.id,
      name: name ?? this.name,
      fullName: fullName ?? this.fullName,
      equipment: equipment == null ? this.equipment : equipment(),
      perHand: perHand ?? this.perHand,
      muscles: muscles ?? this.muscles,
      measurement: measurement ?? this.measurement,
      own: own ?? this.own,
      lastAt: lastAt == null ? this.lastAt : lastAt(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeString(fullName);
    TraitHelpers.serializeOptionEquipmentKind(equipment, serializer);
    serializer.serializeBool(perHand);
    TraitHelpers.serializeVectorMuscle(muscles, serializer);
    measurement.serialize(serializer);
    serializer.serializeBool(own);
    TraitHelpers.serializeOptionF64(lastAt, serializer);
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

    return other is ExerciseCard &&
        id == other.id &&
        name == other.name &&
        fullName == other.fullName &&
        equipment == other.equipment &&
        perHand == other.perHand &&
        listEquals(muscles, other.muscles) &&
        measurement == other.measurement &&
        own == other.own &&
        lastAt == other.lastAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        fullName,
        equipment,
        perHand,
        muscles,
        measurement,
        own,
        lastAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'name: $name, '
          'fullName: $fullName, '
          'equipment: $equipment, '
          'perHand: $perHand, '
          'muscles: $muscles, '
          'measurement: $measurement, '
          'own: $own, '
          'lastAt: $lastAt'
          ')';
      return true;
    }());

    return fullString ?? 'ExerciseCard';
  }
}
