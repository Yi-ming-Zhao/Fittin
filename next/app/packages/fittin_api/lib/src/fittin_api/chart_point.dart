// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class ChartPoint {
  const ChartPoint({
    required this.at,
    required this.value,
    required this.done,
  });

  static ChartPoint deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ChartPoint(
      at: deserializer.deserializeFloat64(),
      value: deserializer.deserializeFloat64(),
      done: DoneSet.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static ChartPoint bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ChartPoint.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double at;
  final double value;
  final DoneSet done;

  ChartPoint copyWith({
    double? at,
    double? value,
    DoneSet? done,
  }) {
    return ChartPoint(
      at: at ?? this.at,
      value: value ?? this.value,
      done: done ?? this.done,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(at);
    serializer.serializeFloat64(value);
    done.serialize(serializer);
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

    return other is ChartPoint
      && at == other.at
      && value == other.value
      && done == other.done;
  }

  @override
  int get hashCode => Object.hash(
        at,
        value,
        done,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'at: $at, '
        'value: $value, '
        'done: $done'
        ')';
      return true;
    }());

    return fullString ?? 'ChartPoint';
  }
}
