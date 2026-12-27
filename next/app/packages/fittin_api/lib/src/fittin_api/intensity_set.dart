// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class IntensitySet {
  const IntensitySet({
    required this.set,
    this.percent,
    required this.heavy,
    this.leftOut,
  });

  static IntensitySet deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IntensitySet(
      set: ReviewedSet.deserialize(deserializer),
      percent: TraitHelpers.deserializeOptionF64(deserializer),
      heavy: deserializer.deserializeBool(),
      leftOut: TraitHelpers.deserializeOptionLeftOut(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static IntensitySet bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = IntensitySet.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final ReviewedSet set;
  final double? percent;
  final bool heavy;
  final LeftOut? leftOut;

  IntensitySet copyWith({
    ReviewedSet? set,
    double? Function()? percent,
    bool? heavy,
    LeftOut? Function()? leftOut,
  }) {
    return IntensitySet(
      set: set ?? this.set,
      percent: percent == null ? this.percent : percent(),
      heavy: heavy ?? this.heavy,
      leftOut: leftOut == null ? this.leftOut : leftOut(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    set.serialize(serializer);
    TraitHelpers.serializeOptionF64(percent, serializer);
    serializer.serializeBool(heavy);
    TraitHelpers.serializeOptionLeftOut(leftOut, serializer);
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

    return other is IntensitySet
      && set == other.set
      && percent == other.percent
      && heavy == other.heavy
      && leftOut == other.leftOut;
  }

  @override
  int get hashCode => Object.hash(
        set,
        percent,
        heavy,
        leftOut,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'set: $set, '
        'percent: $percent, '
        'heavy: $heavy, '
        'leftOut: $leftOut'
        ')';
      return true;
    }());

    return fullString ?? 'IntensitySet';
  }
}
