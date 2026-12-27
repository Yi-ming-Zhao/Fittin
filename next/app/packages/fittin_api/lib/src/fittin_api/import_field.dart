// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ImportField {
  const ImportField();

  void serialize(BinarySerializer serializer);

  static ImportField deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ImportFieldStart.load(deserializer);
      case 1: return ImportFieldDuration.load(deserializer);
      case 2: return ImportFieldDistance.load(deserializer);
      case 3: return ImportFieldActivity.load(deserializer);
      case 4: return ImportFieldPace.load(deserializer);
      case 5: return ImportFieldSpeed.load(deserializer);
      case 6: return ImportFieldHeartRate.load(deserializer);
      case 7: return ImportFieldMaxHeartRate.load(deserializer);
      case 8: return ImportFieldCadence.load(deserializer);
      case 9: return ImportFieldAscent.load(deserializer);
      case 10: return ImportFieldCalories.load(deserializer);
      case 11: return ImportFieldIncline.load(deserializer);
      default: throw Exception('Unknown variant index for ImportField: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ImportField bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ImportField.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ImportFieldStart extends ImportField {
  const ImportFieldStart(
  ) : super();

  static ImportFieldStart load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldStart(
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

    return other is ImportFieldStart;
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

    return fullString ?? 'ImportFieldStart';
  }
}

@immutable
class ImportFieldDuration extends ImportField {
  const ImportFieldDuration(
  ) : super();

  static ImportFieldDuration load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldDuration(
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

    return other is ImportFieldDuration;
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

    return fullString ?? 'ImportFieldDuration';
  }
}

@immutable
class ImportFieldDistance extends ImportField {
  const ImportFieldDistance(
  ) : super();

  static ImportFieldDistance load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldDistance(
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

    return other is ImportFieldDistance;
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

    return fullString ?? 'ImportFieldDistance';
  }
}

@immutable
class ImportFieldActivity extends ImportField {
  const ImportFieldActivity(
  ) : super();

  static ImportFieldActivity load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldActivity(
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

    return other is ImportFieldActivity;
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

    return fullString ?? 'ImportFieldActivity';
  }
}

@immutable
class ImportFieldPace extends ImportField {
  const ImportFieldPace(
  ) : super();

  static ImportFieldPace load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldPace(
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

    return other is ImportFieldPace;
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

    return fullString ?? 'ImportFieldPace';
  }
}

@immutable
class ImportFieldSpeed extends ImportField {
  const ImportFieldSpeed(
  ) : super();

  static ImportFieldSpeed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldSpeed(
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

    return other is ImportFieldSpeed;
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

    return fullString ?? 'ImportFieldSpeed';
  }
}

@immutable
class ImportFieldHeartRate extends ImportField {
  const ImportFieldHeartRate(
  ) : super();

  static ImportFieldHeartRate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldHeartRate(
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

    return other is ImportFieldHeartRate;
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

    return fullString ?? 'ImportFieldHeartRate';
  }
}

@immutable
class ImportFieldMaxHeartRate extends ImportField {
  const ImportFieldMaxHeartRate(
  ) : super();

  static ImportFieldMaxHeartRate load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldMaxHeartRate(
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

    return other is ImportFieldMaxHeartRate;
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

    return fullString ?? 'ImportFieldMaxHeartRate';
  }
}

@immutable
class ImportFieldCadence extends ImportField {
  const ImportFieldCadence(
  ) : super();

  static ImportFieldCadence load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldCadence(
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

    return other is ImportFieldCadence;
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

    return fullString ?? 'ImportFieldCadence';
  }
}

@immutable
class ImportFieldAscent extends ImportField {
  const ImportFieldAscent(
  ) : super();

  static ImportFieldAscent load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldAscent(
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

    return other is ImportFieldAscent;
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

    return fullString ?? 'ImportFieldAscent';
  }
}

@immutable
class ImportFieldCalories extends ImportField {
  const ImportFieldCalories(
  ) : super();

  static ImportFieldCalories load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldCalories(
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

    return other is ImportFieldCalories;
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

    return fullString ?? 'ImportFieldCalories';
  }
}

@immutable
class ImportFieldIncline extends ImportField {
  const ImportFieldIncline(
  ) : super();

  static ImportFieldIncline load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ImportFieldIncline(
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

    return other is ImportFieldIncline;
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

    return fullString ?? 'ImportFieldIncline';
  }
}
