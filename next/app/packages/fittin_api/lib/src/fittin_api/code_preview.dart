// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CodePreview {
  const CodePreview({
    required this.program,
    required this.notes,
  });

  static CodePreview deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CodePreview(
      program: ProgramView.deserialize(deserializer),
      notes: TraitHelpers.deserializeVectorImportNote(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CodePreview bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CodePreview.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ProgramView program;
  final List<ImportNote> notes;

  CodePreview copyWith({
    ProgramView? program,
    List<ImportNote>? notes,
  }) {
    return CodePreview(
      program: program ?? this.program,
      notes: notes ?? this.notes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    program.serialize(serializer);
    TraitHelpers.serializeVectorImportNote(notes, serializer);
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

    return other is CodePreview
      && program == other.program
      && listEquals(notes, other.notes);
  }

  @override
  int get hashCode => Object.hash(
        program,
        notes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'notes: $notes'
        ')';
      return true;
    }());

    return fullString ?? 'CodePreview';
  }
}
