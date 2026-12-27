// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class LapView {
  const LapView({
    required this.number,
    this.km,
    required this.seconds,
    this.pace,
    this.speed,
    required this.automatic,
    required this.share,
  });

  static LapView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LapView(
      number: deserializer.deserializeUint32(),
      km: TraitHelpers.deserializeOptionF64(deserializer),
      seconds: deserializer.deserializeFloat64(),
      pace: TraitHelpers.deserializeOptionF64(deserializer),
      speed: TraitHelpers.deserializeOptionF64(deserializer),
      automatic: deserializer.deserializeBool(),
      share: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static LapView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LapView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int number;
  final double? km;
  final double seconds;
  final double? pace;
  final double? speed;
  final bool automatic;
  final double share;

  LapView copyWith({
    int? number,
    double? Function()? km,
    double? seconds,
    double? Function()? pace,
    double? Function()? speed,
    bool? automatic,
    double? share,
  }) {
    return LapView(
      number: number ?? this.number,
      km: km == null ? this.km : km(),
      seconds: seconds ?? this.seconds,
      pace: pace == null ? this.pace : pace(),
      speed: speed == null ? this.speed : speed(),
      automatic: automatic ?? this.automatic,
      share: share ?? this.share,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(number);
    TraitHelpers.serializeOptionF64(km, serializer);
    serializer.serializeFloat64(seconds);
    TraitHelpers.serializeOptionF64(pace, serializer);
    TraitHelpers.serializeOptionF64(speed, serializer);
    serializer.serializeBool(automatic);
    serializer.serializeFloat64(share);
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

    return other is LapView
      && number == other.number
      && km == other.km
      && seconds == other.seconds
      && pace == other.pace
      && speed == other.speed
      && automatic == other.automatic
      && share == other.share;
  }

  @override
  int get hashCode => Object.hash(
        number,
        km,
        seconds,
        pace,
        speed,
        automatic,
        share,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'number: $number, '
        'km: $km, '
        'seconds: $seconds, '
        'pace: $pace, '
        'speed: $speed, '
        'automatic: $automatic, '
        'share: $share'
        ')';
      return true;
    }());

    return fullString ?? 'LapView';
  }
}
