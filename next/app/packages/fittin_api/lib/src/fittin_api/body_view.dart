// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BodyView {
  const BodyView({
    required this.unit,
    required this.waistUnit,
    required this.weight,
    required this.bodyFat,
    required this.waist,
    required this.log,
    required this.near,
  });

  static BodyView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BodyView(
      unit: WeightUnit.deserialize(deserializer),
      waistUnit: LengthUnit.deserialize(deserializer),
      weight: BodyValue.deserialize(deserializer),
      bodyFat: BodyValue.deserialize(deserializer),
      waist: BodyValue.deserialize(deserializer),
      log: TraitHelpers.deserializeVectorMeasurementView(deserializer),
      near: TraitHelpers.deserializeVectorF64(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BodyView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BodyView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final WeightUnit unit;
  final LengthUnit waistUnit;
  final BodyValue weight;
  final BodyValue bodyFat;
  final BodyValue waist;
  final List<MeasurementView> log;
  final List<double> near;

  BodyView copyWith({
    WeightUnit? unit,
    LengthUnit? waistUnit,
    BodyValue? weight,
    BodyValue? bodyFat,
    BodyValue? waist,
    List<MeasurementView>? log,
    List<double>? near,
  }) {
    return BodyView(
      unit: unit ?? this.unit,
      waistUnit: waistUnit ?? this.waistUnit,
      weight: weight ?? this.weight,
      bodyFat: bodyFat ?? this.bodyFat,
      waist: waist ?? this.waist,
      log: log ?? this.log,
      near: near ?? this.near,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    unit.serialize(serializer);
    waistUnit.serialize(serializer);
    weight.serialize(serializer);
    bodyFat.serialize(serializer);
    waist.serialize(serializer);
    TraitHelpers.serializeVectorMeasurementView(log, serializer);
    TraitHelpers.serializeVectorF64(near, serializer);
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

    return other is BodyView
      && unit == other.unit
      && waistUnit == other.waistUnit
      && weight == other.weight
      && bodyFat == other.bodyFat
      && waist == other.waist
      && listEquals(log, other.log)
      && listEquals(near, other.near);
  }

  @override
  int get hashCode => Object.hash(
        unit,
        waistUnit,
        weight,
        bodyFat,
        waist,
        log,
        near,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'unit: $unit, '
        'waistUnit: $waistUnit, '
        'weight: $weight, '
        'bodyFat: $bodyFat, '
        'waist: $waist, '
        'log: $log, '
        'near: $near'
        ')';
      return true;
    }());

    return fullString ?? 'BodyView';
  }
}
