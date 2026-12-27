// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class MetricField {
  const MetricField({
    required this.metric,
    required this.required,
    required this.least,
    required this.most,
  });

  static MetricField deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MetricField(
      metric: CardioMetric.deserialize(deserializer),
      required: deserializer.deserializeBool(),
      least: deserializer.deserializeFloat64(),
      most: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static MetricField bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MetricField.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final CardioMetric metric;
  final bool required;
  final double least;
  final double most;

  MetricField copyWith({
    CardioMetric? metric,
    bool? required,
    double? least,
    double? most,
  }) {
    return MetricField(
      metric: metric ?? this.metric,
      required: required ?? this.required,
      least: least ?? this.least,
      most: most ?? this.most,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    metric.serialize(serializer);
    serializer.serializeBool(required);
    serializer.serializeFloat64(least);
    serializer.serializeFloat64(most);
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

    return other is MetricField
      && metric == other.metric
      && required == other.required
      && least == other.least
      && most == other.most;
  }

  @override
  int get hashCode => Object.hash(
        metric,
        required,
        least,
        most,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'metric: $metric, '
        'required: $required, '
        'least: $least, '
        'most: $most'
        ')';
      return true;
    }());

    return fullString ?? 'MetricField';
  }
}
