// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Converted {
  const Converted({
    required this.weight,
    required this.loaded,
    required this.plates,
    required this.back,
  });

  static Converted deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Converted(
      weight: Weight.deserialize(deserializer),
      loaded: Weight.deserialize(deserializer),
      plates: Plates.deserialize(deserializer),
      back: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Converted bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Converted.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight weight;
  final Weight loaded;
  final Plates plates;
  final Weight back;

  Converted copyWith({
    Weight? weight,
    Weight? loaded,
    Plates? plates,
    Weight? back,
  }) {
    return Converted(
      weight: weight ?? this.weight,
      loaded: loaded ?? this.loaded,
      plates: plates ?? this.plates,
      back: back ?? this.back,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    weight.serialize(serializer);
    loaded.serialize(serializer);
    plates.serialize(serializer);
    back.serialize(serializer);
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

    return other is Converted &&
        weight == other.weight &&
        loaded == other.loaded &&
        plates == other.plates &&
        back == other.back;
  }

  @override
  int get hashCode => Object.hash(
        weight,
        loaded,
        plates,
        back,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'weight: $weight, '
          'loaded: $loaded, '
          'plates: $plates, '
          'back: $back'
          ')';
      return true;
    }());

    return fullString ?? 'Converted';
  }
}
