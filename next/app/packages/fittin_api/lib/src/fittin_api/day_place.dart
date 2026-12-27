// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DayPlace {
  const DayPlace({
    required this.round,
    required this.block,
    required this.week,
    required this.day,
  });

  static DayPlace deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DayPlace(
      round: deserializer.deserializeUint32(),
      block: deserializer.deserializeUint32(),
      week: deserializer.deserializeUint32(),
      day: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DayPlace bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DayPlace.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int round;
  final int block;
  final int week;
  final int day;

  DayPlace copyWith({
    int? round,
    int? block,
    int? week,
    int? day,
  }) {
    return DayPlace(
      round: round ?? this.round,
      block: block ?? this.block,
      week: week ?? this.week,
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(round);
    serializer.serializeUint32(block);
    serializer.serializeUint32(week);
    serializer.serializeUint32(day);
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

    return other is DayPlace &&
        round == other.round &&
        block == other.block &&
        week == other.week &&
        day == other.day;
  }

  @override
  int get hashCode => Object.hash(
        round,
        block,
        week,
        day,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'round: $round, '
          'block: $block, '
          'week: $week, '
          'day: $day'
          ')';
      return true;
    }());

    return fullString ?? 'DayPlace';
  }
}
