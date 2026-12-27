// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ImportCard {
  const ImportCard({
    required this.record,
    required this.route,
    required this.laps,
    required this.state,
  });

  static ImportCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportCard(
      record: CardioCard.deserialize(deserializer),
      route: deserializer.deserializeBool(),
      laps: deserializer.deserializeUint32(),
      state: ImportState.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ImportCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final CardioCard record;
  final bool route;
  final int laps;
  final ImportState state;

  ImportCard copyWith({
    CardioCard? record,
    bool? route,
    int? laps,
    ImportState? state,
  }) {
    return ImportCard(
      record: record ?? this.record,
      route: route ?? this.route,
      laps: laps ?? this.laps,
      state: state ?? this.state,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    record.serialize(serializer);
    serializer.serializeBool(route);
    serializer.serializeUint32(laps);
    state.serialize(serializer);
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

    return other is ImportCard
      && record == other.record
      && route == other.route
      && laps == other.laps
      && state == other.state;
  }

  @override
  int get hashCode => Object.hash(
        record,
        route,
        laps,
        state,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'record: $record, '
        'route: $route, '
        'laps: $laps, '
        'state: $state'
        ')';
      return true;
    }());

    return fullString ?? 'ImportCard';
  }
}
