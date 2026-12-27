// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlannedDay {
  const PlannedDay({
    required this.day,
    required this.name,
    required this.done,
    required this.minutes,
    required this.slots,
  });

  static PlannedDay deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlannedDay(
      day: deserializer.deserializeUint32(),
      name: deserializer.deserializeString(),
      done: deserializer.deserializeBool(),
      minutes: deserializer.deserializeUint32(),
      slots: TraitHelpers.deserializeVectorPlannedSlot(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlannedDay bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlannedDay.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int day;
  final String name;
  final bool done;
  final int minutes;
  final List<PlannedSlot> slots;

  PlannedDay copyWith({
    int? day,
    String? name,
    bool? done,
    int? minutes,
    List<PlannedSlot>? slots,
  }) {
    return PlannedDay(
      day: day ?? this.day,
      name: name ?? this.name,
      done: done ?? this.done,
      minutes: minutes ?? this.minutes,
      slots: slots ?? this.slots,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(day);
    serializer.serializeString(name);
    serializer.serializeBool(done);
    serializer.serializeUint32(minutes);
    TraitHelpers.serializeVectorPlannedSlot(slots, serializer);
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

    return other is PlannedDay &&
        day == other.day &&
        name == other.name &&
        done == other.done &&
        minutes == other.minutes &&
        listEquals(slots, other.slots);
  }

  @override
  int get hashCode => Object.hash(
        day,
        name,
        done,
        minutes,
        slots,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'day: $day, '
          'name: $name, '
          'done: $done, '
          'minutes: $minutes, '
          'slots: $slots'
          ')';
      return true;
    }());

    return fullString ?? 'PlannedDay';
  }
}
