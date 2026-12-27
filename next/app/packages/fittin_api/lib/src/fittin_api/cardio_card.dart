// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioCard {
  const CardioCard({
    required this.id,
    required this.activity,
    required this.name,
    required this.icon,
    required this.tempo,
    required this.at,
    required this.seconds,
    this.km,
    this.pace,
    this.speed,
    required this.source,
  });

  static CardioCard deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioCard(
      id: deserializer.deserializeString(),
      activity: deserializer.deserializeString(),
      name: deserializer.deserializeString(),
      icon: CardioIcon.deserialize(deserializer),
      tempo: Tempo.deserialize(deserializer),
      at: deserializer.deserializeFloat64(),
      seconds: deserializer.deserializeFloat64(),
      km: TraitHelpers.deserializeOptionF64(deserializer),
      pace: TraitHelpers.deserializeOptionF64(deserializer),
      speed: TraitHelpers.deserializeOptionF64(deserializer),
      source: CardioSource.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioCard bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioCard.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final String activity;
  final String name;
  final CardioIcon icon;
  final Tempo tempo;
  final double at;
  final double seconds;
  final double? km;
  final double? pace;
  final double? speed;
  final CardioSource source;

  CardioCard copyWith({
    String? id,
    String? activity,
    String? name,
    CardioIcon? icon,
    Tempo? tempo,
    double? at,
    double? seconds,
    double? Function()? km,
    double? Function()? pace,
    double? Function()? speed,
    CardioSource? source,
  }) {
    return CardioCard(
      id: id ?? this.id,
      activity: activity ?? this.activity,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      tempo: tempo ?? this.tempo,
      at: at ?? this.at,
      seconds: seconds ?? this.seconds,
      km: km == null ? this.km : km(),
      pace: pace == null ? this.pace : pace(),
      speed: speed == null ? this.speed : speed(),
      source: source ?? this.source,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeString(activity);
    serializer.serializeString(name);
    icon.serialize(serializer);
    tempo.serialize(serializer);
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(seconds);
    TraitHelpers.serializeOptionF64(km, serializer);
    TraitHelpers.serializeOptionF64(pace, serializer);
    TraitHelpers.serializeOptionF64(speed, serializer);
    source.serialize(serializer);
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

    return other is CardioCard
      && id == other.id
      && activity == other.activity
      && name == other.name
      && icon == other.icon
      && tempo == other.tempo
      && at == other.at
      && seconds == other.seconds
      && km == other.km
      && pace == other.pace
      && speed == other.speed
      && source == other.source;
  }

  @override
  int get hashCode => Object.hash(
        id,
        activity,
        name,
        icon,
        tempo,
        at,
        seconds,
        km,
        pace,
        speed,
        source,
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
        'tempo: $tempo, '
        'at: $at, '
        'seconds: $seconds, '
        'km: $km, '
        'pace: $pace, '
        'speed: $speed, '
        'source: $source'
        ')';
      return true;
    }());

    return fullString ?? 'CardioCard';
  }
}
