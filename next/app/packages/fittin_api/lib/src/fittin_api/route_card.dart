// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RouteCard {
  const RouteCard({
    required this.record,
    required this.bytes,
  });

  static RouteCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RouteCard(
      record: CardioCard.deserialize(deserializer),
      bytes: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RouteCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RouteCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final CardioCard record;
  final double bytes;

  RouteCard copyWith({
    CardioCard? record,
    double? bytes,
  }) {
    return RouteCard(
      record: record ?? this.record,
      bytes: bytes ?? this.bytes,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    record.serialize(serializer);
    serializer.serializeFloat64(bytes);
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

    return other is RouteCard
      && record == other.record
      && bytes == other.bytes;
  }

  @override
  int get hashCode => Object.hash(
        record,
        bytes,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'record: $record, '
        'bytes: $bytes'
        ')';
      return true;
    }());

    return fullString ?? 'RouteCard';
  }
}
