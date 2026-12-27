// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class LastUse {
  const LastUse({
    required this.workout,
    required this.title,
    required this.at,
    required this.sets,
  });

  static LastUse deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LastUse(
      workout: deserializer.deserializeString(),
      title: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      sets: TraitHelpers.deserializeVectorDoneSet(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static LastUse bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LastUse.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String workout;
  final String title;
  final double at;
  final List<DoneSet> sets;

  LastUse copyWith({
    String? workout,
    String? title,
    double? at,
    List<DoneSet>? sets,
  }) {
    return LastUse(
      workout: workout ?? this.workout,
      title: title ?? this.title,
      at: at ?? this.at,
      sets: sets ?? this.sets,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(workout);
    serializer.serializeString(title);
    serializer.serializeFloat64(at);
    TraitHelpers.serializeVectorDoneSet(sets, serializer);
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

    return other is LastUse &&
        workout == other.workout &&
        title == other.title &&
        at == other.at &&
        listEquals(sets, other.sets);
  }

  @override
  int get hashCode => Object.hash(
        workout,
        title,
        at,
        sets,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'workout: $workout, '
          'title: $title, '
          'at: $at, '
          'sets: $sets'
          ')';
      return true;
    }());

    return fullString ?? 'LastUse';
  }
}
