// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramUse {
  const ProgramUse({
    required this.id,
    required this.name,
    required this.active,
    required this.days,
  });

  static ProgramUse deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramUse(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      active: deserializer.deserializeBool(),
      days: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProgramUse bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramUse.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final bool active;
  final List<String> days;

  ProgramUse copyWith({
    String? id,
    String? name,
    bool? active,
    List<String>? days,
  }) {
    return ProgramUse(
      id: id ?? this.id,
      name: name ?? this.name,
      active: active ?? this.active,
      days: days ?? this.days,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    serializer.serializeBool(active);
    TraitHelpers.serializeVectorStr(days, serializer);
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

    return other is ProgramUse &&
        id == other.id &&
        name == other.name &&
        active == other.active &&
        listEquals(days, other.days);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        active,
        days,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'name: $name, '
          'active: $active, '
          'days: $days'
          ')';
      return true;
    }());

    return fullString ?? 'ProgramUse';
  }
}
