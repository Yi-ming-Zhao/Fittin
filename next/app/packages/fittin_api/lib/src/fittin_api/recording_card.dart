// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RecordingCard {
  const RecordingCard({
    required this.id,
    required this.activity,
    required this.name,
    required this.icon,
    required this.phase,
    required this.startedAt,
    required this.seconds,
    this.km,
  });

  static RecordingCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingCard(
      id: deserializer.deserializeString(),
      activity: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      icon: CardioIcon.deserialize(deserializer),
      phase: RecordingPhase.deserialize(deserializer),
      startedAt: deserializer.deserializeFloat64(),
      seconds: deserializer.deserializeFloat64(),
      km: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RecordingCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RecordingCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String activity;
  final String name;
  final CardioIcon icon;
  final RecordingPhase phase;
  final double startedAt;
  final double seconds;
  final double? km;

  RecordingCard copyWith({
    String? id,
    String? activity,
    String? name,
    CardioIcon? icon,
    RecordingPhase? phase,
    double? startedAt,
    double? seconds,
    double? Function()? km,
  }) {
    return RecordingCard(
      id: id ?? this.id,
      activity: activity ?? this.activity,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      phase: phase ?? this.phase,
      startedAt: startedAt ?? this.startedAt,
      seconds: seconds ?? this.seconds,
      km: km == null ? this.km : km(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(activity);
    serializer.serializeString(name);
    icon.serialize(serializer);
    phase.serialize(serializer);
    serializer.serializeFloat64(startedAt);
    serializer.serializeFloat64(seconds);
    TraitHelpers.serializeOptionF64(km, serializer);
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

    return other is RecordingCard
      && id == other.id
      && activity == other.activity
      && name == other.name
      && icon == other.icon
      && phase == other.phase
      && startedAt == other.startedAt
      && seconds == other.seconds
      && km == other.km;
  }

  @override
  int get hashCode => Object.hash(
        id,
        activity,
        name,
        icon,
        phase,
        startedAt,
        seconds,
        km,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'activity: $activity, '
        'name: $name, '
        'icon: $icon, '
        'phase: $phase, '
        'startedAt: $startedAt, '
        'seconds: $seconds, '
        'km: $km'
        ')';
      return true;
    }());

    return fullString ?? 'RecordingCard';
  }
}
