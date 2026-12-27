// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Measurement {
  const Measurement();

  void serialize(BinarySerializer serializer);

  static Measurement deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return MeasurementRepetitions.load(deserializer);
      case 1:
        return MeasurementDuration.load(deserializer);
      case 2:
        return MeasurementDistance.load(deserializer);
      default:
        throw Exception('Unknown variant index for Measurement: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Measurement bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Measurement.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class MeasurementRepetitions extends Measurement {
  const MeasurementRepetitions() : super();

  static MeasurementRepetitions load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementRepetitions();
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

    return other is MeasurementRepetitions;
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

    return fullString ?? 'MeasurementRepetitions';
  }
}

@immutable
class MeasurementDuration extends Measurement {
  const MeasurementDuration() : super();

  static MeasurementDuration load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementDuration();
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

    return other is MeasurementDuration;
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

    return fullString ?? 'MeasurementDuration';
  }
}

@immutable
class MeasurementDistance extends Measurement {
  const MeasurementDistance() : super();

  static MeasurementDistance load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = MeasurementDistance();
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

    return other is MeasurementDistance;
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

    return fullString ?? 'MeasurementDistance';
  }
}
