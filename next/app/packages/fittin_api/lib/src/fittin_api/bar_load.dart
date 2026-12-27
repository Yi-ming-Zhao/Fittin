// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BarLoad {
  const BarLoad({
    required this.wanted,
    required this.total,
    required this.bar,
    required this.perSide,
  });

  static BarLoad deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BarLoad(
      wanted: Weight.deserialize(deserializer),
      total: Weight.deserialize(deserializer),
      bar: Weight.deserialize(deserializer),
      perSide: TraitHelpers.deserializeVectorPlateCount(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BarLoad bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BarLoad.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight wanted;
  final Weight total;
  final Weight bar;
  final List<PlateCount> perSide;

  BarLoad copyWith({
    Weight? wanted,
    Weight? total,
    Weight? bar,
    List<PlateCount>? perSide,
  }) {
    return BarLoad(
      wanted: wanted ?? this.wanted,
      total: total ?? this.total,
      bar: bar ?? this.bar,
      perSide: perSide ?? this.perSide,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    wanted.serialize(serializer);
    total.serialize(serializer);
    bar.serialize(serializer);
    TraitHelpers.serializeVectorPlateCount(perSide, serializer);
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

    return other is BarLoad &&
        wanted == other.wanted &&
        total == other.total &&
        bar == other.bar &&
        listEquals(perSide, other.perSide);
  }

  @override
  int get hashCode => Object.hash(
        wanted,
        total,
        bar,
        perSide,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'wanted: $wanted, '
          'total: $total, '
          'bar: $bar, '
          'perSide: $perSide'
          ')';
      return true;
    }());

    return fullString ?? 'BarLoad';
  }
}
