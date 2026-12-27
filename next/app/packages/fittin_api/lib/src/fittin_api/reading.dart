// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Reading {
  const Reading({
    required this.value,
    required this.source,
  });

  static Reading deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Reading(
      value: deserializer.deserializeFloat64(),
      source: ReadingSource.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Reading bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Reading.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double value;
  final ReadingSource source;

  Reading copyWith({
    double? value,
    ReadingSource? source,
  }) {
    return Reading(
      value: value ?? this.value,
      source: source ?? this.source,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(value);
    source.serialize(serializer);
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

    return other is Reading
      && value == other.value
      && source == other.source;
  }

  @override
  int get hashCode => Object.hash(
        value,
        source,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'value: $value, '
        'source: $source'
        ')';
      return true;
    }());

    return fullString ?? 'Reading';
  }
}
