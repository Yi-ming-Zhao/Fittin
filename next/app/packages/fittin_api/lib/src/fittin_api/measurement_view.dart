// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MeasurementView {
  const MeasurementView({
    required this.id,
    required this.at,
    this.weight,
    this.weightChange,
    this.bodyFat,
    this.waist,
    required this.note,
    required this.form,
    required this.deleted,
  });

  static MeasurementView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementView(
      id: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      weight: TraitHelpers.deserializeOptionF64(deserializer),
      weightChange: TraitHelpers.deserializeOptionF64(deserializer),
      bodyFat: TraitHelpers.deserializeOptionF64(deserializer),
      waist: TraitHelpers.deserializeOptionF64(deserializer),
      note: deserializer.deserializeString(),
      form: MeasurementForm.deserialize(deserializer),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MeasurementView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MeasurementView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String id;
  final double at;
  final double? weight;
  final double? weightChange;
  final double? bodyFat;
  final double? waist;
  final String note;
  final MeasurementForm form;
  final bool deleted;

  MeasurementView copyWith({
    String? id,
    double? at,
    double? Function()? weight,
    double? Function()? weightChange,
    double? Function()? bodyFat,
    double? Function()? waist,
    String? note,
    MeasurementForm? form,
    bool? deleted,
  }) {
    return MeasurementView(
      id: id ?? this.id,
      at: at ?? this.at,
      weight: weight == null ? this.weight : weight(),
      weightChange: weightChange == null ? this.weightChange : weightChange(),
      bodyFat: bodyFat == null ? this.bodyFat : bodyFat(),
      waist: waist == null ? this.waist : waist(),
      note: note ?? this.note,
      form: form ?? this.form,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(id);
    serializer.serializeFloat64(at);
    TraitHelpers.serializeOptionF64(weight, serializer);
    TraitHelpers.serializeOptionF64(weightChange, serializer);
    TraitHelpers.serializeOptionF64(bodyFat, serializer);
    TraitHelpers.serializeOptionF64(waist, serializer);
    serializer.serializeString(note);
    form.serialize(serializer);
    serializer.serializeBool(deleted);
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

    return other is MeasurementView
      && id == other.id
      && at == other.at
      && weight == other.weight
      && weightChange == other.weightChange
      && bodyFat == other.bodyFat
      && waist == other.waist
      && note == other.note
      && form == other.form
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        id,
        at,
        weight,
        weightChange,
        bodyFat,
        waist,
        note,
        form,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'id: $id, '
        'at: $at, '
        'weight: $weight, '
        'weightChange: $weightChange, '
        'bodyFat: $bodyFat, '
        'waist: $waist, '
        'note: $note, '
        'form: $form, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'MeasurementView';
  }
}
