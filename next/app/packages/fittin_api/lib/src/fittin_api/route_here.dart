// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RouteHere {
  const RouteHere({
    required this.record,
    required this.id,
  });

  static RouteHere deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RouteHere(
      record: deserializer.deserializeString(),
      id: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RouteHere bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RouteHere.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String record;
  final String id;

  RouteHere copyWith({
    String? record,
    String? id,
  }) {
    return RouteHere(
      record: record ?? this.record,
      id: id ?? this.id,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(record);
    serializer.serializeString(id);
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

    return other is RouteHere
      && record == other.record
      && id == other.id;
  }

  @override
  int get hashCode => Object.hash(
        record,
        id,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'record: $record, '
        'id: $id'
        ')';
      return true;
    }());

    return fullString ?? 'RouteHere';
  }
}
