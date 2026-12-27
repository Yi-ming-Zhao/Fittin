// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class MeasurementProblem {
  const MeasurementProblem();

  void serialize(BinarySerializer serializer);

  static MeasurementProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return MeasurementProblemEmpty.load(deserializer);
      case 1: return MeasurementProblemWeight.load(deserializer);
      case 2: return MeasurementProblemBodyFat.load(deserializer);
      case 3: return MeasurementProblemWaist.load(deserializer);
      case 4: return MeasurementProblemNote.load(deserializer);
      case 5: return MeasurementProblemFuture.load(deserializer);
      default: throw Exception('Unknown variant index for MeasurementProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static MeasurementProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = MeasurementProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class MeasurementProblemEmpty extends MeasurementProblem {
  const MeasurementProblemEmpty(
  ) : super();

  static MeasurementProblemEmpty load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementProblemEmpty(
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

    return other is MeasurementProblemEmpty;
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

    return fullString ?? 'MeasurementProblemEmpty';
  }
}

@immutable
class MeasurementProblemWeight extends MeasurementProblem {
  const MeasurementProblemWeight(
  ) : super();

  static MeasurementProblemWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementProblemWeight(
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

    return other is MeasurementProblemWeight;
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

    return fullString ?? 'MeasurementProblemWeight';
  }
}

@immutable
class MeasurementProblemBodyFat extends MeasurementProblem {
  const MeasurementProblemBodyFat(
  ) : super();

  static MeasurementProblemBodyFat load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementProblemBodyFat(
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

    return other is MeasurementProblemBodyFat;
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

    return fullString ?? 'MeasurementProblemBodyFat';
  }
}

@immutable
class MeasurementProblemWaist extends MeasurementProblem {
  const MeasurementProblemWaist(
  ) : super();

  static MeasurementProblemWaist load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementProblemWaist(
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

    return other is MeasurementProblemWaist;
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

    return fullString ?? 'MeasurementProblemWaist';
  }
}

@immutable
class MeasurementProblemNote extends MeasurementProblem {
  const MeasurementProblemNote(
  ) : super();

  static MeasurementProblemNote load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementProblemNote(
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

    return other is MeasurementProblemNote;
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

    return fullString ?? 'MeasurementProblemNote';
  }
}

@immutable
class MeasurementProblemFuture extends MeasurementProblem {
  const MeasurementProblemFuture(
  ) : super();

  static MeasurementProblemFuture load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementProblemFuture(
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

    return other is MeasurementProblemFuture;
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

    return fullString ?? 'MeasurementProblemFuture';
  }
}
