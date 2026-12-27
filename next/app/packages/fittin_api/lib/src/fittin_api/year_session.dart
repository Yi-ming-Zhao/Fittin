// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class YearSession {
  const YearSession({
    required this.date,
    required this.name,
  });

  static YearSession deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearSession(
      date: Date.deserialize(deserializer),
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static YearSession bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = YearSession.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Date date;
  final String name;

  YearSession copyWith({
    Date? date,
    String? name,
  }) {
    return YearSession(
      date: date ?? this.date,
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    date.serialize(serializer);
    serializer.serializeString(name);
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

    return other is YearSession
      && date == other.date
      && name == other.name;
  }

  @override
  int get hashCode => Object.hash(
        date,
        name,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'date: $date, '
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'YearSession';
  }
}
