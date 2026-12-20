// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ExerciseName {
  const ExerciseName({
    required this.id,
    required this.name,
  });

  static ExerciseName deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ExerciseName(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ExerciseName bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ExerciseName.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;

  ExerciseName copyWith({
    String? id,
    String? name,
  }) {
    return ExerciseName(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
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

    return other is ExerciseName
      && id == other.id
      && name == other.name;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'ExerciseName';
  }
}
