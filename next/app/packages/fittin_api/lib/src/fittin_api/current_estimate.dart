// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CurrentEstimate {
  const CurrentEstimate({
    required this.best,
    this.before,
    this.change30d,
    required this.sessions,
    required this.recent,
  });

  static CurrentEstimate deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CurrentEstimate(
      best: StrengthPoint.deserialize(deserializer),
      before: TraitHelpers.deserializeOptionStrengthPoint(deserializer),
      change30d: TraitHelpers.deserializeOptionWeight(deserializer),
      sessions: deserializer.deserializeUint32(),
      recent: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CurrentEstimate bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CurrentEstimate.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final StrengthPoint best;
  final StrengthPoint? before;
  final Weight? change30d;
  final int sessions;
  final bool recent;

  CurrentEstimate copyWith({
    StrengthPoint? best,
    StrengthPoint? Function()? before,
    Weight? Function()? change30d,
    int? sessions,
    bool? recent,
  }) {
    return CurrentEstimate(
      best: best ?? this.best,
      before: before == null ? this.before : before(),
      change30d: change30d == null ? this.change30d : change30d(),
      sessions: sessions ?? this.sessions,
      recent: recent ?? this.recent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    best.serialize(serializer);
    TraitHelpers.serializeOptionStrengthPoint(before, serializer);
    TraitHelpers.serializeOptionWeight(change30d, serializer);
    serializer.serializeUint32(sessions);
    serializer.serializeBool(recent);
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

    return other is CurrentEstimate &&
        best == other.best &&
        before == other.before &&
        change30d == other.change30d &&
        sessions == other.sessions &&
        recent == other.recent;
  }

  @override
  int get hashCode => Object.hash(
        best,
        before,
        change30d,
        sessions,
        recent,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'best: $best, '
          'before: $before, '
          'change30d: $change30d, '
          'sessions: $sessions, '
          'recent: $recent'
          ')';
      return true;
    }());

    return fullString ?? 'CurrentEstimate';
  }
}
