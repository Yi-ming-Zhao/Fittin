// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MovedDay {
  const MovedDay({
    required this.what,
    required this.name,
    this.from,
    this.to,
  });

  static MovedDay deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MovedDay(
      what: DayOf.deserialize(deserializer),
      name: deserializer.deserializeString(),
      from: TraitHelpers.deserializeOptionDate(deserializer),
      to: TraitHelpers.deserializeOptionDate(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MovedDay bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MovedDay.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final DayOf what;
  final String name;
  final Date? from;
  final Date? to;

  MovedDay copyWith({
    DayOf? what,
    String? name,
    Date? Function()? from,
    Date? Function()? to,
  }) {
    return MovedDay(
      what: what ?? this.what,
      name: name ?? this.name,
      from: from == null ? this.from : from(),
      to: to == null ? this.to : to(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    what.serialize(serializer);
    serializer.serializeString(name);
    TraitHelpers.serializeOptionDate(from, serializer);
    TraitHelpers.serializeOptionDate(to, serializer);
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

    return other is MovedDay
      && what == other.what
      && name == other.name
      && from == other.from
      && to == other.to;
  }

  @override
  int get hashCode => Object.hash(
        what,
        name,
        from,
        to,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'what: $what, '
        'name: $name, '
        'from: $from, '
        'to: $to'
        ')';
      return true;
    }());

    return fullString ?? 'MovedDay';
  }
}
