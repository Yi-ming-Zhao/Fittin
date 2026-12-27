// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Total {
  const Total({
    required this.total,
    this.change30d,
  });

  static Total deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Total(
      total: Weight.deserialize(deserializer),
      change30d: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Total bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Total.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight total;
  final Weight? change30d;

  Total copyWith({
    Weight? total,
    Weight? Function()? change30d,
  }) {
    return Total(
      total: total ?? this.total,
      change30d: change30d == null ? this.change30d : change30d(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    total.serialize(serializer);
    TraitHelpers.serializeOptionWeight(change30d, serializer);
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

    return other is Total
      && total == other.total
      && change30d == other.change30d;
  }

  @override
  int get hashCode => Object.hash(
        total,
        change30d,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'total: $total, '
        'change30d: $change30d'
        ')';
      return true;
    }());

    return fullString ?? 'Total';
  }
}
