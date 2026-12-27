// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ProgramProblem {
  const ProgramProblem({
    required this.place,
    required this.problem,
  });

  static ProgramProblem deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProgramProblem(
      place: ProgramPlace.deserialize(deserializer),
      problem: ProgramFault.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ProgramProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProgramProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ProgramPlace place;
  final ProgramFault problem;

  ProgramProblem copyWith({
    ProgramPlace? place,
    ProgramFault? problem,
  }) {
    return ProgramProblem(
      place: place ?? this.place,
      problem: problem ?? this.problem,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    place.serialize(serializer);
    problem.serialize(serializer);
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

    return other is ProgramProblem
      && place == other.place
      && problem == other.problem;
  }

  @override
  int get hashCode => Object.hash(
        place,
        problem,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'place: $place, '
        'problem: $problem'
        ')';
      return true;
    }());

    return fullString ?? 'ProgramProblem';
  }
}
