// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class IgnoredChange {
  const IgnoredChange({
    required this.change,
    required this.why,
  });

  static IgnoredChange deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = IgnoredChange(
      change: deserializer.deserializeUint32(),
      why: IgnoredWhy.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static IgnoredChange bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = IgnoredChange.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int change;
  final IgnoredWhy why;

  IgnoredChange copyWith({
    int? change,
    IgnoredWhy? why,
  }) {
    return IgnoredChange(
      change: change ?? this.change,
      why: why ?? this.why,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(change);
    why.serialize(serializer);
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

    return other is IgnoredChange
      && change == other.change
      && why == other.why;
  }

  @override
  int get hashCode => Object.hash(
        change,
        why,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'change: $change, '
        'why: $why'
        ')';
      return true;
    }());

    return fullString ?? 'IgnoredChange';
  }
}
