// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioRecordView {
  const CardioRecordView({
    required this.card,
    this.elapsed,
    required this.metrics,
    required this.note,
    required this.laps,
    required this.route,
    required this.fields,
    required this.form,
    required this.deleted,
  });

  static CardioRecordView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioRecordView(
      card: CardioCard.deserialize(deserializer),
      elapsed: TraitHelpers.deserializeOptionF64(deserializer),
      metrics: TraitHelpers.deserializeVectorMetricValue(deserializer),
      note: deserializer.deserializeString(),
      laps: TraitHelpers.deserializeVectorLapView(deserializer),
      route: deserializer.deserializeBool(),
      fields: TraitHelpers.deserializeVectorMetricField(deserializer),
      form: CardioForm.deserialize(deserializer),
      deleted: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioRecordView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioRecordView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final CardioCard card;
  final double? elapsed;
  final List<MetricValue> metrics;
  final String note;
  final List<LapView> laps;
  final bool route;
  final List<MetricField> fields;
  final CardioForm form;
  final bool deleted;

  CardioRecordView copyWith({
    CardioCard? card,
    double? Function()? elapsed,
    List<MetricValue>? metrics,
    String? note,
    List<LapView>? laps,
    bool? route,
    List<MetricField>? fields,
    CardioForm? form,
    bool? deleted,
  }) {
    return CardioRecordView(
      card: card ?? this.card,
      elapsed: elapsed == null ? this.elapsed : elapsed(),
      metrics: metrics ?? this.metrics,
      note: note ?? this.note,
      laps: laps ?? this.laps,
      route: route ?? this.route,
      fields: fields ?? this.fields,
      form: form ?? this.form,
      deleted: deleted ?? this.deleted,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    card.serialize(serializer);
    TraitHelpers.serializeOptionF64(elapsed, serializer);
    TraitHelpers.serializeVectorMetricValue(metrics, serializer);
    serializer.serializeString(note);
    TraitHelpers.serializeVectorLapView(laps, serializer);
    serializer.serializeBool(route);
    TraitHelpers.serializeVectorMetricField(fields, serializer);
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

    return other is CardioRecordView
      && card == other.card
      && elapsed == other.elapsed
      && listEquals(metrics, other.metrics)
      && note == other.note
      && listEquals(laps, other.laps)
      && route == other.route
      && listEquals(fields, other.fields)
      && form == other.form
      && deleted == other.deleted;
  }

  @override
  int get hashCode => Object.hash(
        card,
        elapsed,
        metrics,
        note,
        laps,
        route,
        fields,
        form,
        deleted,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'card: $card, '
        'elapsed: $elapsed, '
        'metrics: $metrics, '
        'note: $note, '
        'laps: $laps, '
        'route: $route, '
        'fields: $fields, '
        'form: $form, '
        'deleted: $deleted'
        ')';
      return true;
    }());

    return fullString ?? 'CardioRecordView';
  }
}
