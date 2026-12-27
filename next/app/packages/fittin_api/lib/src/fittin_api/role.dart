// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Role {
  const Role();

  void serialize(BinarySerializer serializer);

  static Role deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return RoleWarmup.load(deserializer);
      case 1:
        return RoleWork.load(deserializer);
      default:
        throw Exception('Unknown variant index for Role: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static Role bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Role.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class RoleWarmup extends Role {
  const RoleWarmup() : super();

  static RoleWarmup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RoleWarmup();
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

    return other is RoleWarmup;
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

    return fullString ?? 'RoleWarmup';
  }
}

@immutable
class RoleWork extends Role {
  const RoleWork() : super();

  static RoleWork load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RoleWork();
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

    return other is RoleWork;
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

    return fullString ?? 'RoleWork';
  }
}
