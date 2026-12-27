// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Plates {
  const Plates({
    required this.bar,
    required this.collarEach,
    required this.bothSides,
    required this.perSide,
    required this.overSleeve,
  });

  static Plates deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Plates(
      bar: Weight.deserialize(deserializer),
      collarEach: Weight.deserialize(deserializer),
      bothSides: deserializer.deserializeBool(),
      perSide: TraitHelpers.deserializeVectorPlateCount(deserializer),
      overSleeve: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Plates bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Plates.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight bar;
  final Weight collarEach;
  final bool bothSides;
  final List<PlateCount> perSide;
  final bool overSleeve;

  Plates copyWith({
    Weight? bar,
    Weight? collarEach,
    bool? bothSides,
    List<PlateCount>? perSide,
    bool? overSleeve,
  }) {
    return Plates(
      bar: bar ?? this.bar,
      collarEach: collarEach ?? this.collarEach,
      bothSides: bothSides ?? this.bothSides,
      perSide: perSide ?? this.perSide,
      overSleeve: overSleeve ?? this.overSleeve,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    bar.serialize(serializer);
    collarEach.serialize(serializer);
    serializer.serializeBool(bothSides);
    TraitHelpers.serializeVectorPlateCount(perSide, serializer);
    serializer.serializeBool(overSleeve);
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

    return other is Plates
      && bar == other.bar
      && collarEach == other.collarEach
      && bothSides == other.bothSides
      && listEquals(perSide, other.perSide)
      && overSleeve == other.overSleeve;
  }

  @override
  int get hashCode => Object.hash(
        bar,
        collarEach,
        bothSides,
        perSide,
        overSleeve,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'bar: $bar, '
        'collarEach: $collarEach, '
        'bothSides: $bothSides, '
        'perSide: $perSide, '
        'overSleeve: $overSleeve'
        ')';
      return true;
    }());

    return fullString ?? 'Plates';
  }
}
