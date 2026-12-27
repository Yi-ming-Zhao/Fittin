// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramCard {
  const ProgramCard({
    required this.id,
    required this.name,
    required this.description,
    required this.blocks,
    required this.weeks,
    required this.daysAWeek,
    required this.ends,
    required this.builtin,
    required this.active,
    required this.dayNames,
    required this.exercises,
  });

  static ProgramCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramCard(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      description: deserializer.deserializeString(),
      blocks: deserializer.deserializeUint32(),
      weeks: deserializer.deserializeUint32(),
      daysAWeek: deserializer.deserializeUint32(),
      ends: deserializer.deserializeBool(),
      builtin: deserializer.deserializeBool(),
      active: deserializer.deserializeBool(),
      dayNames: TraitHelpers.deserializeVectorStr(deserializer),
      exercises: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProgramCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final String description;
  final int blocks;
  final int weeks;
  final int daysAWeek;
  final bool ends;
  final bool builtin;
  final bool active;
  final List<String> dayNames;
  final int exercises;

  ProgramCard copyWith({
    String? id,
    String? name,
    String? description,
    int? blocks,
    int? weeks,
    int? daysAWeek,
    bool? ends,
    bool? builtin,
    bool? active,
    List<String>? dayNames,
    int? exercises,
  }) {
    return ProgramCard(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      blocks: blocks ?? this.blocks,
      weeks: weeks ?? this.weeks,
      daysAWeek: daysAWeek ?? this.daysAWeek,
      ends: ends ?? this.ends,
      builtin: builtin ?? this.builtin,
      active: active ?? this.active,
      dayNames: dayNames ?? this.dayNames,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeString(description);
    serializer.serializeUint32(blocks);
    serializer.serializeUint32(weeks);
    serializer.serializeUint32(daysAWeek);
    serializer.serializeBool(ends);
    serializer.serializeBool(builtin);
    serializer.serializeBool(active);
    TraitHelpers.serializeVectorStr(dayNames, serializer);
    serializer.serializeUint32(exercises);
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

    return other is ProgramCard &&
        id == other.id &&
        name == other.name &&
        description == other.description &&
        blocks == other.blocks &&
        weeks == other.weeks &&
        daysAWeek == other.daysAWeek &&
        ends == other.ends &&
        builtin == other.builtin &&
        active == other.active &&
        listEquals(dayNames, other.dayNames) &&
        exercises == other.exercises;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        description,
        blocks,
        weeks,
        daysAWeek,
        ends,
        builtin,
        active,
        dayNames,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'name: $name, '
          'description: $description, '
          'blocks: $blocks, '
          'weeks: $weeks, '
          'daysAWeek: $daysAWeek, '
          'ends: $ends, '
          'builtin: $builtin, '
          'active: $active, '
          'dayNames: $dayNames, '
          'exercises: $exercises'
          ')';
      return true;
    }());

    return fullString ?? 'ProgramCard';
  }
}
