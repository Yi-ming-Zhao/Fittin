// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MetricValue {
  const MetricValue({
    required this.metric,
    required this.value,
  });

  static MetricValue deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MetricValue(
      metric: CardioMetric.deserialize(deserializer),
      value: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MetricValue bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MetricValue.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final CardioMetric metric;
  final double value;

  MetricValue copyWith({
    CardioMetric? metric,
    double? value,
  }) {
    return MetricValue(
      metric: metric ?? this.metric,
      value: value ?? this.value,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    metric.serialize(serializer);
    serializer.serializeFloat64(value);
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

    return other is MetricValue
      && metric == other.metric
      && value == other.value;
  }

  @override
  int get hashCode => Object.hash(
        metric,
        value,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'metric: $metric, '
        'value: $value'
        ')';
      return true;
    }());

    return fullString ?? 'MetricValue';
  }
}
