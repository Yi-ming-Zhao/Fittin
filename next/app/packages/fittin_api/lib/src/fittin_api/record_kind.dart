// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class RecordKind {
  const RecordKind();

  void serialize(BinarySerializer serializer);

  static RecordKind deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return RecordKindEstimatedMax.load(deserializer);
      case 1:
        return RecordKindWeight.load(deserializer);
      default:
        throw Exception('Unknown variant index for RecordKind: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static RecordKind bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RecordKind.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class RecordKindEstimatedMax extends RecordKind {
  const RecordKindEstimatedMax({
    required this.e1rm,
    required this.before,
  }) : super();

  static RecordKindEstimatedMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordKindEstimatedMax(
      e1rm: Weight.deserialize(deserializer),
      before: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight e1rm;
  final Weight before;

  RecordKindEstimatedMax copyWith({
    Weight? e1rm,
    Weight? before,
  }) {
    return RecordKindEstimatedMax(
      e1rm: e1rm ?? this.e1rm,
      before: before ?? this.before,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    e1rm.serialize(serializer);
    before.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RecordKindEstimatedMax && e1rm == other.e1rm && before == other.before;
  }

  @override
  int get hashCode => Object.hash(
        e1rm,
        before,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'e1rm: $e1rm, '
          'before: $before'
          ')';
      return true;
    }());

    return fullString ?? 'RecordKindEstimatedMax';
  }
}

@immutable
class RecordKindWeight extends RecordKind {
  const RecordKindWeight({
    required this.before,
  }) : super();

  static RecordKindWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordKindWeight(
      before: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight before;

  RecordKindWeight copyWith({
    Weight? before,
  }) {
    return RecordKindWeight(
      before: before ?? this.before,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    before.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is RecordKindWeight && before == other.before;
  }

  @override
  int get hashCode => before.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'before: $before'
          ')';
      return true;
    }());

    return fullString ?? 'RecordKindWeight';
  }
}
