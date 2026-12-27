// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class CardioProblem {
  const CardioProblem();

  void serialize(BinarySerializer serializer);

  static CardioProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return CardioProblemMissing.load(deserializer);
      case 1: return CardioProblemRange.load(deserializer);
      case 2: return CardioProblemHeartRates.load(deserializer);
      case 3: return CardioProblemElapsed.load(deserializer);
      case 4: return CardioProblemNote.load(deserializer);
      case 5: return CardioProblemFuture.load(deserializer);
      default: throw Exception('Unknown variant index for CardioProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static CardioProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class CardioProblemMissing extends CardioProblem {
  const CardioProblemMissing({
    required this.metric,
  }) : super();

  static CardioProblemMissing load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioProblemMissing(
      metric: CardioMetric.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioMetric metric;

  CardioProblemMissing copyWith({
    CardioMetric? metric,
  }) {
    return CardioProblemMissing(
      metric: metric ?? this.metric,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    metric.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioProblemMissing
      && metric == other.metric;
  }

  @override
  int get hashCode => metric.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'metric: $metric'
        ')';
      return true;
    }());

    return fullString ?? 'CardioProblemMissing';
  }
}

@immutable
class CardioProblemRange extends CardioProblem {
  const CardioProblemRange({
    required this.metric,
  }) : super();

  static CardioProblemRange load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioProblemRange(
      metric: CardioMetric.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final CardioMetric metric;

  CardioProblemRange copyWith({
    CardioMetric? metric,
  }) {
    return CardioProblemRange(
      metric: metric ?? this.metric,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    metric.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioProblemRange
      && metric == other.metric;
  }

  @override
  int get hashCode => metric.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'metric: $metric'
        ')';
      return true;
    }());

    return fullString ?? 'CardioProblemRange';
  }
}

@immutable
class CardioProblemHeartRates extends CardioProblem {
  const CardioProblemHeartRates(
  ) : super();

  static CardioProblemHeartRates load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioProblemHeartRates(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioProblemHeartRates;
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

    return fullString ?? 'CardioProblemHeartRates';
  }
}

@immutable
class CardioProblemElapsed extends CardioProblem {
  const CardioProblemElapsed(
  ) : super();

  static CardioProblemElapsed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioProblemElapsed(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioProblemElapsed;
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

    return fullString ?? 'CardioProblemElapsed';
  }
}

@immutable
class CardioProblemNote extends CardioProblem {
  const CardioProblemNote(
  ) : super();

  static CardioProblemNote load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioProblemNote(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioProblemNote;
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

    return fullString ?? 'CardioProblemNote';
  }
}

@immutable
class CardioProblemFuture extends CardioProblem {
  const CardioProblemFuture(
  ) : super();

  static CardioProblemFuture load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioProblemFuture(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioProblemFuture;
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

    return fullString ?? 'CardioProblemFuture';
  }
}
