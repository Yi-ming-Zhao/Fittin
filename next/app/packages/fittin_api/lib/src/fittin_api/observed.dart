// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Observed {
  const Observed({
    this.left,
    this.outcome,
    this.standardMet,
    required this.setup,
  });

  static Observed deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Observed(
      left: TraitHelpers.deserializeOptionU32(deserializer),
      outcome: TraitHelpers.deserializeOptionOutcome(deserializer),
      standardMet: TraitHelpers.deserializeOptionBool(deserializer),
      setup: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Observed bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Observed.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int? left;
  final Outcome? outcome;
  final bool? standardMet;
  final String setup;

  Observed copyWith({
    int? Function()? left,
    Outcome? Function()? outcome,
    bool? Function()? standardMet,
    String? setup,
  }) {
    return Observed(
      left: left == null ? this.left : left(),
      outcome: outcome == null ? this.outcome : outcome(),
      standardMet: standardMet == null ? this.standardMet : standardMet(),
      setup: setup ?? this.setup,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionU32(left, serializer);
    TraitHelpers.serializeOptionOutcome(outcome, serializer);
    TraitHelpers.serializeOptionBool(standardMet, serializer);
    serializer.serializeString(setup);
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

    return other is Observed
      && left == other.left
      && outcome == other.outcome
      && standardMet == other.standardMet
      && setup == other.setup;
  }

  @override
  int get hashCode => Object.hash(
        left,
        outcome,
        standardMet,
        setup,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'left: $left, '
        'outcome: $outcome, '
        'standardMet: $standardMet, '
        'setup: $setup'
        ')';
      return true;
    }());

    return fullString ?? 'Observed';
  }
}
