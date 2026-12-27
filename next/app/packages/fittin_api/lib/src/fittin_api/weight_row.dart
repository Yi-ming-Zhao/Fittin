// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class WeightRow {
  const WeightRow({
    required this.first,
    required this.last,
    required this.step,
  });

  static WeightRow deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = WeightRow(
      first: Weight.deserialize(deserializer),
      last: Weight.deserialize(deserializer),
      step: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static WeightRow bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = WeightRow.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight first;
  final Weight last;
  final Weight step;

  WeightRow copyWith({
    Weight? first,
    Weight? last,
    Weight? step,
  }) {
    return WeightRow(
      first: first ?? this.first,
      last: last ?? this.last,
      step: step ?? this.step,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    first.serialize(serializer);
    last.serialize(serializer);
    step.serialize(serializer);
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

    return other is WeightRow
      && first == other.first
      && last == other.last
      && step == other.step;
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        step,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'first: $first, '
        'last: $last, '
        'step: $step'
        ')';
      return true;
    }());

    return fullString ?? 'WeightRow';
  }
}
