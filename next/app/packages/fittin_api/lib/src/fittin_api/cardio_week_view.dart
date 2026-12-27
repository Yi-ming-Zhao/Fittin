// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioWeekView {
  const CardioWeekView({
    required this.first,
    required this.last,
    required this.current,
    required this.total,
    required this.cards,
  });

  static CardioWeekView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioWeekView(
      first: Date.deserialize(deserializer),
      last: Date.deserialize(deserializer),
      current: deserializer.deserializeBool(),
      total: CardioWeek.deserialize(deserializer),
      cards: TraitHelpers.deserializeVectorCardioCard(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioWeekView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioWeekView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date first;
  final Date last;
  final bool current;
  final CardioWeek total;
  final List<CardioCard> cards;

  CardioWeekView copyWith({
    Date? first,
    Date? last,
    bool? current,
    CardioWeek? total,
    List<CardioCard>? cards,
  }) {
    return CardioWeekView(
      first: first ?? this.first,
      last: last ?? this.last,
      current: current ?? this.current,
      total: total ?? this.total,
      cards: cards ?? this.cards,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    first.serialize(serializer);
    last.serialize(serializer);
    serializer.serializeBool(current);
    total.serialize(serializer);
    TraitHelpers.serializeVectorCardioCard(cards, serializer);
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

    return other is CardioWeekView
      && first == other.first
      && last == other.last
      && current == other.current
      && total == other.total
      && listEquals(cards, other.cards);
  }

  @override
  int get hashCode => Object.hash(
        first,
        last,
        current,
        total,
        cards,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'first: $first, '
        'last: $last, '
        'current: $current, '
        'total: $total, '
        'cards: $cards'
        ')';
      return true;
    }());

    return fullString ?? 'CardioWeekView';
  }
}
