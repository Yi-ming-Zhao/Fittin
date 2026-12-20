// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class DayCard {
  const DayCard({
    required this.day,
    required this.name,
    required this.done,
    required this.exercises,
  });

  static DayCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DayCard(
      day: deserializer.deserializeUint32(),
      name: deserializer.deserializeString(),
      done: deserializer.deserializeBool(),
      exercises: TraitHelpers.deserializeVectorStr(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static DayCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DayCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int day;
  final String name;
  final bool done;
  final List<String> exercises;

  DayCard copyWith({
    int? day,
    String? name,
    bool? done,
    List<String>? exercises,
  }) {
    return DayCard(
      day: day ?? this.day,
      name: name ?? this.name,
      done: done ?? this.done,
      exercises: exercises ?? this.exercises,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(day);
    serializer.serializeString(name);
    serializer.serializeBool(done);
    TraitHelpers.serializeVectorStr(exercises, serializer);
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

    return other is DayCard
      && day == other.day
      && name == other.name
      && done == other.done
      && listEquals(exercises, other.exercises);
  }

  @override
  int get hashCode => Object.hash(
        day,
        name,
        done,
        exercises,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'day: $day, '
        'name: $name, '
        'done: $done, '
        'exercises: $exercises'
        ')';
      return true;
    }());

    return fullString ?? 'DayCard';
  }
}
