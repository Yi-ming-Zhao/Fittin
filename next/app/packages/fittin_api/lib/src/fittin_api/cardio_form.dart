// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class CardioForm {
  const CardioForm({
    required this.activity,
    required this.at,
    required this.metrics,
    this.elapsed,
    required this.note,
  });

  static CardioForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioForm(
      activity: deserializer.deserializeString(),
      at: deserializer.deserializeFloat64(),
      metrics: TraitHelpers.deserializeVectorMetricValue(deserializer),
      elapsed: TraitHelpers.deserializeOptionF64(deserializer),
      note: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static CardioForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String activity;
  final double at;
  final List<MetricValue> metrics;
  final double? elapsed;
  final String note;

  CardioForm copyWith({
    String? activity,
    double? at,
    List<MetricValue>? metrics,
    double? Function()? elapsed,
    String? note,
  }) {
    return CardioForm(
      activity: activity ?? this.activity,
      at: at ?? this.at,
      metrics: metrics ?? this.metrics,
      elapsed: elapsed == null ? this.elapsed : elapsed(),
      note: note ?? this.note,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(activity);
    serializer.serializeFloat64(at);
    TraitHelpers.serializeVectorMetricValue(metrics, serializer);
    TraitHelpers.serializeOptionF64(elapsed, serializer);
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

    return other is CardioForm
      && activity == other.activity
      && at == other.at
      && listEquals(metrics, other.metrics)
      && elapsed == other.elapsed
      && note == other.note;
  }

  @override
  int get hashCode => Object.hash(
        activity,
        at,
        metrics,
        elapsed,
        note,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'activity: $activity, '
        'at: $at, '
        'metrics: $metrics, '
        'elapsed: $elapsed, '
        'note: $note'
        ')';
      return true;
    }());

    return fullString ?? 'CardioForm';
  }
}
