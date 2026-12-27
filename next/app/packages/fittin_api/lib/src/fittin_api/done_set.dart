// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DoneSet {
  const DoneSet({
    this.weight,
    required this.reps,
    this.rpe,
  });

  static DoneSet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DoneSet(
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      reps: deserializer.deserializeUint32(),
      rpe: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DoneSet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DoneSet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight? weight;
  final int reps;
  final double? rpe;

  DoneSet copyWith({
    Weight? Function()? weight,
    int? reps,
    double? Function()? rpe,
  }) {
    return DoneSet(
      weight: weight == null ? this.weight : weight(),
      reps: reps ?? this.reps,
      rpe: rpe == null ? this.rpe : rpe(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionWeight(weight, serializer);
    serializer.serializeUint32(reps);
    TraitHelpers.serializeOptionF64(rpe, serializer);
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

    return other is DoneSet
      && weight == other.weight
      && reps == other.reps
      && rpe == other.rpe;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        reps,
        rpe,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weight: $weight, '
        'reps: $reps, '
        'rpe: $rpe'
        ')';
      return true;
    }());

    return fullString ?? 'DoneSet';
  }
}
