// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BodyValue {
  const BodyValue({
    this.latest,
    this.at,
    this.change,
    this.beforeAt,
    this.average,
    required this.days,
    this.weekChange,
    required this.points,
  });

  static BodyValue deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyValue(
      latest: TraitHelpers.deserializeOptionF64(deserializer),
      at: TraitHelpers.deserializeOptionF64(deserializer),
      change: TraitHelpers.deserializeOptionF64(deserializer),
      beforeAt: TraitHelpers.deserializeOptionF64(deserializer),
      average: TraitHelpers.deserializeOptionF64(deserializer),
      days: deserializer.deserializeUint32(),
      weekChange: TraitHelpers.deserializeOptionF64(deserializer),
      points: TraitHelpers.deserializeVectorBodyPoint(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BodyValue bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BodyValue.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double? latest;
  final double? at;
  final double? change;
  final double? beforeAt;
  final double? average;
  final int days;
  final double? weekChange;
  final List<BodyPoint> points;

  BodyValue copyWith({
    double? Function()? latest,
    double? Function()? at,
    double? Function()? change,
    double? Function()? beforeAt,
    double? Function()? average,
    int? days,
    double? Function()? weekChange,
    List<BodyPoint>? points,
  }) {
    return BodyValue(
      latest: latest == null ? this.latest : latest(),
      at: at == null ? this.at : at(),
      change: change == null ? this.change : change(),
      beforeAt: beforeAt == null ? this.beforeAt : beforeAt(),
      average: average == null ? this.average : average(),
      days: days ?? this.days,
      weekChange: weekChange == null ? this.weekChange : weekChange(),
      points: points ?? this.points,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    TraitHelpers.serializeOptionF64(latest, serializer);
    TraitHelpers.serializeOptionF64(at, serializer);
    TraitHelpers.serializeOptionF64(change, serializer);
    TraitHelpers.serializeOptionF64(beforeAt, serializer);
    TraitHelpers.serializeOptionF64(average, serializer);
    serializer.serializeUint32(days);
    TraitHelpers.serializeOptionF64(weekChange, serializer);
    TraitHelpers.serializeVectorBodyPoint(points, serializer);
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

    return other is BodyValue
      && latest == other.latest
      && at == other.at
      && change == other.change
      && beforeAt == other.beforeAt
      && average == other.average
      && days == other.days
      && weekChange == other.weekChange
      && listEquals(points, other.points);
  }

  @override
  int get hashCode => Object.hash(
        latest,
        at,
        change,
        beforeAt,
        average,
        days,
        weekChange,
        points,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'latest: $latest, '
        'at: $at, '
        'change: $change, '
        'beforeAt: $beforeAt, '
        'average: $average, '
        'days: $days, '
        'weekChange: $weekChange, '
        'points: $points'
        ')';
      return true;
    }());

    return fullString ?? 'BodyValue';
  }
}
