// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class RatedForm {
  const RatedForm({
    required this.percent,
    required this.hard,
  });

  static RatedForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RatedForm(
      percent: deserializer.deserializeFloat64(),
      hard: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static RatedForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RatedForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final double percent;
  final double hard;

  RatedForm copyWith({
    double? percent,
    double? hard,
  }) {
    return RatedForm(
      percent: percent ?? this.percent,
      hard: hard ?? this.hard,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeFloat64(percent);
    serializer.serializeFloat64(hard);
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

    return other is RatedForm
      && percent == other.percent
      && hard == other.hard;
  }

  @override
  int get hashCode => Object.hash(
        percent,
        hard,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'percent: $percent, '
        'hard: $hard'
        ')';
      return true;
    }());

    return fullString ?? 'RatedForm';
  }
}
