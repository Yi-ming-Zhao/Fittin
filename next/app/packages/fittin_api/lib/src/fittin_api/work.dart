// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class Work {
  const Work({
    required this.volume,
    required this.hardSets,
  });

  static Work deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = Work(
      volume: Weight.deserialize(deserializer),
      hardSets: deserializer.deserializeUint32(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static Work bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Work.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final Weight volume;
  final int hardSets;

  Work copyWith({
    Weight? volume,
    int? hardSets,
  }) {
    return Work(
      volume: volume ?? this.volume,
      hardSets: hardSets ?? this.hardSets,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    volume.serialize(serializer);
    serializer.serializeUint32(hardSets);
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

    return other is Work
      && volume == other.volume
      && hardSets == other.hardSets;
  }

  @override
  int get hashCode => Object.hash(
        volume,
        hardSets,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'volume: $volume, '
        'hardSets: $hardSets'
        ')';
      return true;
    }());

    return fullString ?? 'Work';
  }
}
