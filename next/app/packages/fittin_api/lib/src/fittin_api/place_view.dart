// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class PlaceView {
  const PlaceView({
    required this.round,
    required this.block,
    required this.week,
    required this.doneDays,
    required this.finished,
  });

  static PlaceView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PlaceView(
      round: deserializer.deserializeUint32(),
      block: deserializer.deserializeUint32(),
      week: deserializer.deserializeUint32(),
      doneDays: TraitHelpers.deserializeVectorU32(deserializer),
      finished: deserializer.deserializeBool(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static PlaceView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PlaceView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final int round;
  final int block;
  final int week;
  final List<int> doneDays;
  final bool finished;

  PlaceView copyWith({
    int? round,
    int? block,
    int? week,
    List<int>? doneDays,
    bool? finished,
  }) {
    return PlaceView(
      round: round ?? this.round,
      block: block ?? this.block,
      week: week ?? this.week,
      doneDays: doneDays ?? this.doneDays,
      finished: finished ?? this.finished,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeUint32(round);
    serializer.serializeUint32(block);
    serializer.serializeUint32(week);
    TraitHelpers.serializeVectorU32(doneDays, serializer);
    serializer.serializeBool(finished);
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

    return other is PlaceView &&
        round == other.round &&
        block == other.block &&
        week == other.week &&
        listEquals(doneDays, other.doneDays) &&
        finished == other.finished;
  }

  @override
  int get hashCode => Object.hash(
        round,
        block,
        week,
        doneDays,
        finished,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'round: $round, '
          'block: $block, '
          'week: $week, '
          'doneDays: $doneDays, '
          'finished: $finished'
          ')';
      return true;
    }());

    return fullString ?? 'PlaceView';
  }
}
