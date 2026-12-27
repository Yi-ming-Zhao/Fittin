// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class BlockView {
  const BlockView({
    required this.name,
    required this.weeks,
  });

  static BlockView deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = BlockView(
      name: deserializer.deserializeString(),
      weeks: TraitHelpers.deserializeVectorWeekView(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static BlockView bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = BlockView.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final String name;
  final List<WeekView> weeks;

  BlockView copyWith({
    String? name,
    List<WeekView>? weeks,
  }) {
    return BlockView(
      name: name ?? this.name,
      weeks: weeks ?? this.weeks,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeString(name);
    TraitHelpers.serializeVectorWeekView(weeks, serializer);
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

    return other is BlockView
      && name == other.name
      && listEquals(weeks, other.weeks);
  }

  @override
  int get hashCode => Object.hash(
        name,
        weeks,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name, '
        'weeks: $weeks'
        ')';
      return true;
    }());

    return fullString ?? 'BlockView';
  }
}
