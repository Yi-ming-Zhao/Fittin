// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Setup {
  const Setup({
    required this.program,
    required this.maxes,
  });

  static Setup deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Setup(
      program: ProgramCard.deserialize(deserializer),
      maxes: TraitHelpers.deserializeVectorMaxView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Setup bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Setup.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ProgramCard program;
  final List<MaxView> maxes;

  Setup copyWith({
    ProgramCard? program,
    List<MaxView>? maxes,
  }) {
    return Setup(
      program: program ?? this.program,
      maxes: maxes ?? this.maxes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    program.serialize(serializer);
    TraitHelpers.serializeVectorMaxView(maxes, serializer);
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

    return other is Setup
      && program == other.program
      && listEquals(maxes, other.maxes);
  }

  @override
  int get hashCode => Object.hash(
        program,
        maxes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'program: $program, '
        'maxes: $maxes'
        ')';
      return true;
    }());

    return fullString ?? 'Setup';
  }
}
