// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MonthView {
  const MonthView({
    required this.year,
    required this.month,
    required this.sessions,
    required this.volume,
  });

  static MonthView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MonthView(
      year: deserializer.deserializeInt32(),
      month: deserializer.deserializeUint32(),
      sessions: deserializer.deserializeUint32(),
      volume: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MonthView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MonthView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int year;
  final int month;
  final int sessions;
  final Weight volume;

  MonthView copyWith({
    int? year,
    int? month,
    int? sessions,
    Weight? volume,
  }) {
    return MonthView(
      year: year ?? this.year,
      month: month ?? this.month,
      sessions: sessions ?? this.sessions,
      volume: volume ?? this.volume,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeInt32(year);
    serializer.serializeUint32(month);
    serializer.serializeUint32(sessions);
    volume.serialize(serializer);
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

    return other is MonthView &&
        year == other.year &&
        month == other.month &&
        sessions == other.sessions &&
        volume == other.volume;
  }

  @override
  int get hashCode => Object.hash(
        year,
        month,
        sessions,
        volume,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'year: $year, '
          'month: $month, '
          'sessions: $sessions, '
          'volume: $volume'
          ')';
      return true;
    }());

    return fullString ?? 'MonthView';
  }
}
