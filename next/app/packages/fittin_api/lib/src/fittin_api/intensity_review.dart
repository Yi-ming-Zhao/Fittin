// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class IntensityReview {
  const IntensityReview({
    required this.reps,
    this.inol,
    required this.sets,
  });

  static IntensityReview deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IntensityReview(
      reps: deserializer.deserializeUint32(),
      inol: TraitHelpers.deserializeOptionF64(deserializer),
      sets: TraitHelpers.deserializeVectorIntensitySet(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static IntensityReview bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = IntensityReview.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int reps;
  final double? inol;
  final List<IntensitySet> sets;

  IntensityReview copyWith({
    int? reps,
    double? Function()? inol,
    List<IntensitySet>? sets,
  }) {
    return IntensityReview(
      reps: reps ?? this.reps,
      inol: inol == null ? this.inol : inol(),
      sets: sets ?? this.sets,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(reps);
    TraitHelpers.serializeOptionF64(inol, serializer);
    TraitHelpers.serializeVectorIntensitySet(sets, serializer);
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

    return other is IntensityReview
      && reps == other.reps
      && inol == other.inol
      && listEquals(sets, other.sets);
  }

  @override
  int get hashCode => Object.hash(
        reps,
        inol,
        sets,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'reps: $reps, '
        'inol: $inol, '
        'sets: $sets'
        ')';
      return true;
    }());

    return fullString ?? 'IntensityReview';
  }
}
