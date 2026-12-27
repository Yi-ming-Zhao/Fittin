// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class DropLoadForm {
  const DropLoadForm();

  void serialize(BinarySerializer serializer);

  static DropLoadForm deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return DropLoadFormLess.load(deserializer);
      case 1: return DropLoadFormFixed.load(deserializer);
      default: throw Exception('Unknown variant index for DropLoadForm: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static DropLoadForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = DropLoadForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class DropLoadFormLess extends DropLoadForm {
  const DropLoadFormLess({
    required this.percent,
  }) : super();

  static DropLoadFormLess load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DropLoadFormLess(
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double percent;

  DropLoadFormLess copyWith({
    double? percent,
  }) {
    return DropLoadFormLess(
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DropLoadFormLess
      && percent == other.percent;
  }

  @override
  int get hashCode => percent.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'percent: $percent'
        ')';
      return true;
    }());

    return fullString ?? 'DropLoadFormLess';
  }
}

@immutable
class DropLoadFormFixed extends DropLoadForm {
  const DropLoadFormFixed({
    required this.weight,
  }) : super();

  static DropLoadFormFixed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = DropLoadFormFixed(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  DropLoadFormFixed copyWith({
    Weight? weight,
  }) {
    return DropLoadFormFixed(
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is DropLoadFormFixed
      && weight == other.weight;
  }

  @override
  int get hashCode => weight.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'weight: $weight'
        ')';
      return true;
    }());

    return fullString ?? 'DropLoadFormFixed';
  }
}
