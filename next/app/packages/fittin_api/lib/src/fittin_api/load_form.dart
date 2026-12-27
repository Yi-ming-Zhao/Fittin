// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class LoadForm {
  const LoadForm();

  void serialize(BinarySerializer serializer);

  static LoadForm deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return LoadFormOpen.load(deserializer);
      case 1:
        return LoadFormFixed.load(deserializer);
      case 2:
        return LoadFormOfMax.load(deserializer);
      case 3:
        return LoadFormBackOff.load(deserializer);
      case 4:
        return LoadFormOfWorking.load(deserializer);
      default:
        throw Exception('Unknown variant index for LoadForm: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static LoadForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LoadForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class LoadFormOpen extends LoadForm {
  const LoadFormOpen() : super();

  static LoadFormOpen load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadFormOpen();
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is LoadFormOpen;
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          ')';
      return true;
    }());

    return fullString ?? 'LoadFormOpen';
  }
}

@immutable
class LoadFormFixed extends LoadForm {
  const LoadFormFixed({
    required this.weight,
  }) : super();

  static LoadFormFixed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadFormFixed(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  LoadFormFixed copyWith({
    Weight? weight,
  }) {
    return LoadFormFixed(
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

    return other is LoadFormFixed && weight == other.weight;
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

    return fullString ?? 'LoadFormFixed';
  }
}

@immutable
class LoadFormOfMax extends LoadForm {
  const LoadFormOfMax({
    required this.percent,
  }) : super();

  static LoadFormOfMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadFormOfMax(
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double percent;

  LoadFormOfMax copyWith({
    double? percent,
  }) {
    return LoadFormOfMax(
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is LoadFormOfMax && percent == other.percent;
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

    return fullString ?? 'LoadFormOfMax';
  }
}

@immutable
class LoadFormBackOff extends LoadForm {
  const LoadFormBackOff({
    required this.percent,
  }) : super();

  static LoadFormBackOff load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadFormBackOff(
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double percent;

  LoadFormBackOff copyWith({
    double? percent,
  }) {
    return LoadFormBackOff(
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is LoadFormBackOff && percent == other.percent;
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

    return fullString ?? 'LoadFormBackOff';
  }
}

@immutable
class LoadFormOfWorking extends LoadForm {
  const LoadFormOfWorking({
    required this.percent,
  }) : super();

  static LoadFormOfWorking load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadFormOfWorking(
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double percent;

  LoadFormOfWorking copyWith({
    double? percent,
  }) {
    return LoadFormOfWorking(
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is LoadFormOfWorking && percent == other.percent;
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

    return fullString ?? 'LoadFormOfWorking';
  }
}
