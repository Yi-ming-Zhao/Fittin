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

  ProgramCard copyWith({
    String? id,
    String? name,
    String? description,
    int? blocks,
    int? weeks,
    int? daysAWeek,
    bool? ends,
  }) {
    return ProgramCard(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      blocks: blocks ?? this.blocks,
      weeks: weeks ?? this.weeks,
      daysAWeek: daysAWeek ?? this.daysAWeek,
      ends: ends ?? this.ends,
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

    return other is ProgramCard
      && id == other.id
      && name == other.name
      && description == other.description
      && blocks == other.blocks
      && weeks == other.weeks
      && daysAWeek == other.daysAWeek
      && ends == other.ends;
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
        'ends: $ends'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramCard';
  }
}
