// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class StepBackForm {
  const StepBackForm({
    required this.misses,
    required this.lessPercent,
  });

  static StepBackForm deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = StepBackForm(
      misses: deserializer.deserializeUint32(),
      lessPercent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static StepBackForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = StepBackForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int misses;
  final double lessPercent;

  StepBackForm copyWith({
    int? misses,
    double? lessPercent,
  }) {
    return StepBackForm(
      misses: misses ?? this.misses,
      lessPercent: lessPercent ?? this.lessPercent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(misses);
    serializer.serializeFloat64(lessPercent);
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

    return other is StepBackForm
      && misses == other.misses
      && lessPercent == other.lessPercent;
  }

  @override
  int get hashCode => Object.hash(
        misses,
        lessPercent,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'misses: $misses, '
        'lessPercent: $lessPercent'
        ')';
      return true;
    }());

    return fullString ?? 'StepBackForm';
  }
}
