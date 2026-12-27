// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MeasurementForm {
  const MeasurementForm({
    required this.at,
    this.weight,
    this.bodyFat,
    this.waist,
    required this.note,
  });

  static MeasurementForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementForm(
      at: deserializer.deserializeFloat64(),
      weight: TraitHelpers.deserializeOptionWeight(deserializer),
      bodyFat: TraitHelpers.deserializeOptionF64(deserializer),
      waist: TraitHelpers.deserializeOptionLength(deserializer),
      note: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MeasurementForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MeasurementForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double at;
  final Weight? weight;
  final double? bodyFat;
  final Length? waist;
  final String note;

  MeasurementForm copyWith({
    double? at,
    Weight? Function()? weight,
    double? Function()? bodyFat,
    Length? Function()? waist,
    String? note,
  }) {
    return MeasurementForm(
      at: at ?? this.at,
      weight: weight == null ? this.weight : weight(),
      bodyFat: bodyFat == null ? this.bodyFat : bodyFat(),
      waist: waist == null ? this.waist : waist(),
      note: note ?? this.note,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(at);
    TraitHelpers.serializeOptionWeight(weight, serializer);
    TraitHelpers.serializeOptionF64(bodyFat, serializer);
    TraitHelpers.serializeOptionLength(waist, serializer);
    serializer.serializeString(note);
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

    return other is MeasurementForm
      && at == other.at
      && weight == other.weight
      && bodyFat == other.bodyFat
      && waist == other.waist
      && note == other.note;
  }

  @override
  int get hashCode => Object.hash(
        at,
        weight,
        bodyFat,
        waist,
        note,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at, '
        'weight: $weight, '
        'bodyFat: $bodyFat, '
        'waist: $waist, '
        'note: $note'
        ')';
      return true;
    }());

    return fullString ?? 'MeasurementForm';
  }
}
