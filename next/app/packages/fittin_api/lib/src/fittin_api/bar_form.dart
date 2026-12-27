// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BarForm {
  const BarForm({
    required this.id,
    required this.name,
    required this.weight,
    this.collarEach,
    required this.exercises,
  });

  static BarForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BarForm(
      id: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      weight: Weight.deserialize(deserializer),
      collarEach: TraitHelpers.deserializeOptionWeight(deserializer),
      exercises: TraitHelpers.deserializeVectorExerciseName(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BarForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BarForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String name;
  final Weight weight;
  final Weight? collarEach;
  final List<ExerciseName> exercises;

  BarForm copyWith({
    String? id,
    String? name,
    Weight? weight,
    Weight? Function()? collarEach,
    List<ExerciseName>? exercises,
  }) {
    return BarForm(
      id: id ?? this.id,
      name: name ?? this.name,
      weight: weight ?? this.weight,
      collarEach: collarEach == null ? this.collarEach : collarEach(),
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(name);
    weight.serialize(serializer);
    TraitHelpers.serializeOptionWeight(collarEach, serializer);
    TraitHelpers.serializeVectorExerciseName(exercises, serializer);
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

    return other is BarForm &&
        id == other.id &&
        name == other.name &&
        weight == other.weight &&
        collarEach == other.collarEach &&
        listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        weight,
        collarEach,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'id: $id, '
          'name: $name, '
          'weight: $weight, '
          'collarEach: $collarEach, '
          'exercises: $exercises'
          ')';
      return true;
    }());

    return fullString ?? 'BarForm';
  }
}
