// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Improved {
  const Improved({
    required this.exercise,
    required this.change30d,
  });

  static Improved deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Improved(
      exercise: ExerciseName.deserialize(deserializer),
      change30d: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Improved bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Improved.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ExerciseName exercise;
  final Weight change30d;

  Improved copyWith({
    ExerciseName? exercise,
    Weight? change30d,
  }) {
    return Improved(
      exercise: exercise ?? this.exercise,
      change30d: change30d ?? this.change30d,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    exercise.serialize(serializer);
    change30d.serialize(serializer);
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

    return other is Improved
      && exercise == other.exercise
      && change30d == other.change30d;
  }

  @override
  int get hashCode => Object.hash(
        exercise,
        change30d,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'exercise: $exercise, '
        'change30d: $change30d'
        ')';
      return true;
    }());

    return fullString ?? 'Improved';
  }
}
