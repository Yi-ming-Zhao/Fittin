// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class FormView {
  const FormView({
    required this.program,
    required this.problems,
  });

  static FormView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = FormView(
      program: ProgramView.deserialize(deserializer),
      problems: TraitHelpers.deserializeVectorProgramProblem(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static FormView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = FormView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ProgramView program;
  final List<ProgramProblem> problems;

  FormView copyWith({
    ProgramView? program,
    List<ProgramProblem>? problems,
  }) {
    return FormView(
      program: program ?? this.program,
      problems: problems ?? this.problems,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    program.serialize(serializer);
    TraitHelpers.serializeVectorProgramProblem(problems, serializer);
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

    return other is FormView
      && program == other.program
      && listEquals(problems, other.problems);
  }

  @override
  int get hashCode => Object.hash(
        program,
        problems,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'problems: $problems'
        ')';
      return true;
    }());

    return fullString ?? 'FormView';
  }
}
