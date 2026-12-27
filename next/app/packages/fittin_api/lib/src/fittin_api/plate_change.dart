// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlateChange {
  const PlateChange({
    required this.plate,
    required this.count,
  });

  static PlateChange deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlateChange(
      plate: Weight.deserialize(deserializer),
      count: deserializer.deserializeInt32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlateChange bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlateChange.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight plate;
  final int count;

  PlateChange copyWith({
    Weight? plate,
    int? count,
  }) {
    return PlateChange(
      plate: plate ?? this.plate,
      count: count ?? this.count,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    plate.serialize(serializer);
    serializer.serializeInt32(count);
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

    return other is PlateChange
      && plate == other.plate
      && count == other.count;
  }

  @override
  int get hashCode => Object.hash(
        plate,
        count,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'plate: $plate, '
        'count: $count'
        ')';
      return true;
    }());

    return fullString ?? 'PlateChange';
  }
}
