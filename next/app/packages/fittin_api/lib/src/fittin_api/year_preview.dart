// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

@immutable
class YearPreview {
  const YearPreview({
    required this.after,
    required this.moved,
  });

  static YearPreview deserialize(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = YearPreview(
      after: YearPlan.deserialize(deserializer),
      moved: TraitHelpers.deserializeVectorMovedDay(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  static YearPreview bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = YearPreview.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }

  final YearPlan after;
  final List<MovedDay> moved;

  YearPreview copyWith({
    YearPlan? after,
    List<MovedDay>? moved,
  }) {
    return YearPreview(
      after: after ?? this.after,
      moved: moved ?? this.moved,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    after.serialize(serializer);
    TraitHelpers.serializeVectorMovedDay(moved, serializer);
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

    return other is YearPreview
      && after == other.after
      && listEquals(moved, other.moved);
  }

  @override
  int get hashCode => Object.hash(
        after,
        moved,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'after: $after, '
        'moved: $moved'
        ')';
      return true;
    }());

    return fullString ?? 'YearPreview';
  }
}
