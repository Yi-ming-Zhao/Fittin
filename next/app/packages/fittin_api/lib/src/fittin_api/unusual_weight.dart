// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class UnusualWeight {
  const UnusualWeight({
    required this.last,
    required this.times,
    this.instead,
  });

  static UnusualWeight deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = UnusualWeight(
      last: Weight.deserialize(deserializer),
      times: deserializer.deserializeFloat64(),
      instead: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static UnusualWeight bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = UnusualWeight.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight last;
  final double times;
  final Weight? instead;

  UnusualWeight copyWith({
    Weight? last,
    double? times,
    Weight? Function()? instead,
  }) {
    return UnusualWeight(
      last: last ?? this.last,
      times: times ?? this.times,
      instead: instead == null ? this.instead : instead(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    last.serialize(serializer);
    serializer.serializeFloat64(times);
    TraitHelpers.serializeOptionWeight(instead, serializer);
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

    return other is UnusualWeight
      && last == other.last
      && times == other.times
      && instead == other.instead;
  }

  @override
  int get hashCode => Object.hash(
        last,
        times,
        instead,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'last: $last, '
        'times: $times, '
        'instead: $instead'
        ')';
      return true;
    }());

    return fullString ?? 'UnusualWeight';
  }
}
