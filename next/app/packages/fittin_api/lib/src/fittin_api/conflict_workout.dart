// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ConflictWorkout {
  const ConflictWorkout({
    required this.id,
    required this.title,
    required this.startedAt,
  });

  static ConflictWorkout deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ConflictWorkout(
      id: deserializer.deserializeString(),
      title: deserializer.deserializeString(),
      startedAt: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ConflictWorkout bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ConflictWorkout.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String title;
  final double startedAt;

  ConflictWorkout copyWith({
    String? id,
    String? title,
    double? startedAt,
  }) {
    return ConflictWorkout(
      id: id ?? this.id,
      title: title ?? this.title,
      startedAt: startedAt ?? this.startedAt,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(title);
    serializer.serializeFloat64(startedAt);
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

    return other is ConflictWorkout
      && id == other.id
      && title == other.title
      && startedAt == other.startedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        startedAt,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'title: $title, '
        'startedAt: $startedAt'
        ')';
      return true;
    }());

    return fullString ?? 'ConflictWorkout';
  }
}
