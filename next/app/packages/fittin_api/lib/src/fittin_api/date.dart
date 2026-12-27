// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Date {
  const Date({
    required this.year,
    required this.month,
    required this.day,
  });

  static Date deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Date(
      year: deserializer.deserializeInt32(),
      month: deserializer.deserializeUint32(),
      day: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Date bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Date.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int year;
  final int month;
  final int day;

  Date copyWith({
    int? year,
    int? month,
    int? day,
  }) {
    return Date(
      year: year ?? this.year,
      month: month ?? this.month,
      day: day ?? this.day,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeInt32(year);
    serializer.serializeUint32(month);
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

    return other is Date
      && year == other.year
      && month == other.month
      && day == other.day;
  }

  @override
  int get hashCode => Object.hash(
        year,
        month,
        day,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'year: $year, '
        'month: $month, '
        'day: $day'
        ')';
      return true;
    }());

    return fullString ?? 'Date';
  }
}
