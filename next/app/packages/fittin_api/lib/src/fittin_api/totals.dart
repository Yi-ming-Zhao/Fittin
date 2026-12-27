// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Totals {
  const Totals({
    required this.volume,
    required this.setsDone,
    required this.setsPlanned,
    this.duration,
    this.best,
  });

  static Totals deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Totals(
      volume: Weight.deserialize(deserializer),
      setsDone: deserializer.deserializeUint32(),
      setsPlanned: deserializer.deserializeUint32(),
      duration: TraitHelpers.deserializeOptionF64(deserializer),
      best: TraitHelpers.deserializeOptionBestSet(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Totals bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Totals.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight volume;
  final int setsDone;
  final int setsPlanned;
  final double? duration;
  final BestSet? best;

  Totals copyWith({
    Weight? volume,
    int? setsDone,
    int? setsPlanned,
    double? Function()? duration,
    BestSet? Function()? best,
  }) {
    return Totals(
      volume: volume ?? this.volume,
      setsDone: setsDone ?? this.setsDone,
      setsPlanned: setsPlanned ?? this.setsPlanned,
      duration: duration == null ? this.duration : duration(),
      best: best == null ? this.best : best(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    volume.serialize(serializer);
    serializer.serializeUint32(setsDone);
    serializer.serializeUint32(setsPlanned);
    TraitHelpers.serializeOptionF64(duration, serializer);
    TraitHelpers.serializeOptionBestSet(best, serializer);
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

    return other is Totals &&
        volume == other.volume &&
        setsDone == other.setsDone &&
        setsPlanned == other.setsPlanned &&
        duration == other.duration &&
        best == other.best;
  }

  @override
  int get hashCode => Object.hash(
        volume,
        setsDone,
        setsPlanned,
        duration,
        best,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'volume: $volume, '
          'setsDone: $setsDone, '
          'setsPlanned: $setsPlanned, '
          'duration: $duration, '
          'best: $best'
          ')';
      return true;
    }());

    return fullString ?? 'Totals';
  }
}
