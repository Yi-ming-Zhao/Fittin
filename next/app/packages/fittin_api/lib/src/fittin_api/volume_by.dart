// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class VolumeBy {
  const VolumeBy();

  void serialize(BinarySerializer serializer);

  static VolumeBy deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return VolumeByWeek.load(deserializer);
      case 1:
        return VolumeByPlanWeek.load(deserializer);
      default:
        throw Exception('Unknown variant index for VolumeBy: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static VolumeBy bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = VolumeBy.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class VolumeByWeek extends VolumeBy {
  const VolumeByWeek() : super();

  static VolumeByWeek load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VolumeByWeek();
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

    return other is VolumeByWeek;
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

    return fullString ?? 'VolumeByWeek';
  }
}

@immutable
class VolumeByPlanWeek extends VolumeBy {
  const VolumeByPlanWeek() : super();

  static VolumeByPlanWeek load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = VolumeByPlanWeek();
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

    return other is VolumeByPlanWeek;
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

    return fullString ?? 'VolumeByPlanWeek';
  }
}
