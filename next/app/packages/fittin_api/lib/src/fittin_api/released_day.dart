// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ReleasedDay {
  const ReleasedDay({
    required this.at,
    required this.card,
  });

  static ReleasedDay deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ReleasedDay(
      at: DayPlace.deserialize(deserializer),
      card: DayCard.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ReleasedDay bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ReleasedDay.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final DayPlace at;
  final DayCard card;

  ReleasedDay copyWith({
    DayPlace? at,
    DayCard? card,
  }) {
    return ReleasedDay(
      at: at ?? this.at,
      card: card ?? this.card,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    at.serialize(serializer);
    card.serialize(serializer);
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

    return other is ReleasedDay
      && at == other.at
      && card == other.card;
  }

  @override
  int get hashCode => Object.hash(
        at,
        card,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at, '
        'card: $card'
        ')';
      return true;
    }());

    return fullString ?? 'ReleasedDay';
  }
}
