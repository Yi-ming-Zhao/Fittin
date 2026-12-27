// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioWeek {
  const CardioWeek({
    required this.activities,
    required this.seconds,
    this.km,
  });

  static CardioWeek deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioWeek(
      activities: deserializer.deserializeUint32(),
      seconds: deserializer.deserializeFloat64(),
      km: TraitHelpers.deserializeOptionF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioWeek bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioWeek.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int activities;
  final double seconds;
  final double? km;

  CardioWeek copyWith({
    int? activities,
    double? seconds,
    double? Function()? km,
  }) {
    return CardioWeek(
      activities: activities ?? this.activities,
      seconds: seconds ?? this.seconds,
      km: km == null ? this.km : km(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(activities);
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

    return other is CardioWeek
      && activities == other.activities
      && seconds == other.seconds
      && km == other.km;
  }

  @override
  int get hashCode => Object.hash(
        activities,
        seconds,
        km,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'activities: $activities, '
        'seconds: $seconds, '
        'km: $km'
        ')';
      return true;
    }());

    return fullString ?? 'CardioWeek';
  }
}
