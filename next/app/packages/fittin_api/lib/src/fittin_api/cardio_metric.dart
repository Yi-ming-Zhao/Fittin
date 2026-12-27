// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class CardioMetric {
  const CardioMetric();

  void serialize(BinarySerializer serializer);

  static CardioMetric deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return CardioMetricDuration.load(deserializer);
      case 1: return CardioMetricDistance.load(deserializer);
      case 2: return CardioMetricSpeed.load(deserializer);
      case 3: return CardioMetricPace.load(deserializer);
      case 4: return CardioMetricIncline.load(deserializer);
      case 5: return CardioMetricHeartRate.load(deserializer);
      case 6: return CardioMetricMaxHeartRate.load(deserializer);
      case 7: return CardioMetricCadence.load(deserializer);
      case 8: return CardioMetricAscent.load(deserializer);
      case 9: return CardioMetricCalories.load(deserializer);
      case 10: return CardioMetricSteps.load(deserializer);
      case 11: return CardioMetricStrokes.load(deserializer);
      case 12: return CardioMetricPoolLength.load(deserializer);
      case 13: return CardioMetricResistance.load(deserializer);
      case 14: return CardioMetricPower.load(deserializer);
      default: throw Exception('Unknown variant index for CardioMetric: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static CardioMetric bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CardioMetric.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class CardioMetricDuration extends CardioMetric {
  const CardioMetricDuration(
  ) : super();

  static CardioMetricDuration load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricDuration(
    );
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

    return other is CardioMetricDuration;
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

    return fullString ?? 'CardioMetricDuration';
  }
}

@immutable
class CardioMetricDistance extends CardioMetric {
  const CardioMetricDistance(
  ) : super();

  static CardioMetricDistance load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricDistance(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricDistance;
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

    return fullString ?? 'CardioMetricDistance';
  }
}

@immutable
class CardioMetricSpeed extends CardioMetric {
  const CardioMetricSpeed(
  ) : super();

  static CardioMetricSpeed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricSpeed(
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

    return other is CardioMetricSpeed;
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

    return fullString ?? 'CardioMetricSpeed';
  }
}

@immutable
class CardioMetricPace extends CardioMetric {
  const CardioMetricPace(
  ) : super();

  static CardioMetricPace load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricPace(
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

    return other is CardioMetricPace;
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

    return fullString ?? 'CardioMetricPace';
  }
}

@immutable
class CardioMetricIncline extends CardioMetric {
  const CardioMetricIncline(
  ) : super();

  static CardioMetricIncline load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricIncline(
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

    return other is CardioMetricIncline;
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

    return fullString ?? 'CardioMetricIncline';
  }
}

@immutable
class CardioMetricHeartRate extends CardioMetric {
  const CardioMetricHeartRate(
  ) : super();

  static CardioMetricHeartRate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricHeartRate(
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

    return other is CardioMetricHeartRate;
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

    return fullString ?? 'CardioMetricHeartRate';
  }
}

@immutable
class CardioMetricMaxHeartRate extends CardioMetric {
  const CardioMetricMaxHeartRate(
  ) : super();

  static CardioMetricMaxHeartRate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricMaxHeartRate(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricMaxHeartRate;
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

    return fullString ?? 'CardioMetricMaxHeartRate';
  }
}

@immutable
class CardioMetricCadence extends CardioMetric {
  const CardioMetricCadence(
  ) : super();

  static CardioMetricCadence load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricCadence(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricCadence;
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

    return fullString ?? 'CardioMetricCadence';
  }
}

@immutable
class CardioMetricAscent extends CardioMetric {
  const CardioMetricAscent(
  ) : super();

  static CardioMetricAscent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricAscent(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricAscent;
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

    return fullString ?? 'CardioMetricAscent';
  }
}

@immutable
class CardioMetricCalories extends CardioMetric {
  const CardioMetricCalories(
  ) : super();

  static CardioMetricCalories load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricCalories(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricCalories;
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

    return fullString ?? 'CardioMetricCalories';
  }
}

@immutable
class CardioMetricSteps extends CardioMetric {
  const CardioMetricSteps(
  ) : super();

  static CardioMetricSteps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricSteps(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(10);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricSteps;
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

    return fullString ?? 'CardioMetricSteps';
  }
}

@immutable
class CardioMetricStrokes extends CardioMetric {
  const CardioMetricStrokes(
  ) : super();

  static CardioMetricStrokes load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricStrokes(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(11);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricStrokes;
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

    return fullString ?? 'CardioMetricStrokes';
  }
}

@immutable
class CardioMetricPoolLength extends CardioMetric {
  const CardioMetricPoolLength(
  ) : super();

  static CardioMetricPoolLength load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricPoolLength(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(12);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricPoolLength;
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

    return fullString ?? 'CardioMetricPoolLength';
  }
}

@immutable
class CardioMetricResistance extends CardioMetric {
  const CardioMetricResistance(
  ) : super();

  static CardioMetricResistance load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricResistance(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(13);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricResistance;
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

    return fullString ?? 'CardioMetricResistance';
  }
}

@immutable
class CardioMetricPower extends CardioMetric {
  const CardioMetricPower(
  ) : super();

  static CardioMetricPower load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CardioMetricPower(
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(14);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is CardioMetricPower;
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

    return fullString ?? 'CardioMetricPower';
  }
}
