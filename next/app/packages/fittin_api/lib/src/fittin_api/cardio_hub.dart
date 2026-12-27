// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioHub {
  const CardioHub({
    required this.open,
    required this.quick,
    required this.week,
    required this.recent,
    required this.records,
  });

  static CardioHub deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioHub(
      open: TraitHelpers.deserializeVectorRecordingCard(deserializer),
      quick: TraitHelpers.deserializeVectorCardioActivityView(deserializer),
      week: CardioWeek.deserialize(deserializer),
      recent: TraitHelpers.deserializeVectorCardioCard(deserializer),
      records: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioHub bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioHub.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final List<RecordingCard> open;
  final List<CardioActivityView> quick;
  final CardioWeek week;
  final List<CardioCard> recent;
  final int records;

  CardioHub copyWith({
    List<RecordingCard>? open,
    List<CardioActivityView>? quick,
    CardioWeek? week,
    List<CardioCard>? recent,
    int? records,
  }) {
    return CardioHub(
      open: open ?? this.open,
      quick: quick ?? this.quick,
      week: week ?? this.week,
      recent: recent ?? this.recent,
      records: records ?? this.records,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeVectorRecordingCard(open, serializer);
    TraitHelpers.serializeVectorCardioActivityView(quick, serializer);
    week.serialize(serializer);
    TraitHelpers.serializeVectorCardioCard(recent, serializer);
    serializer.serializeUint32(records);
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

    return other is CardioHub
      && listEquals(open, other.open)
      && listEquals(quick, other.quick)
      && week == other.week
      && listEquals(recent, other.recent)
      && records == other.records;
  }

  @override
  int get hashCode => Object.hash(
        open,
        quick,
        week,
        recent,
        records,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'open: $open, '
        'quick: $quick, '
        'week: $week, '
        'recent: $recent, '
        'records: $records'
        ')';
      return true;
    }());

    return fullString ?? 'CardioHub';
  }
}
