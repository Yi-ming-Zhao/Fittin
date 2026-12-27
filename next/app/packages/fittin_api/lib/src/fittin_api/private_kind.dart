// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class PrivateKind {
  const PrivateKind();

  void serialize(BinarySerializer serializer);

  static PrivateKind deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return PrivateKindCycle.load(deserializer);
      case 1: return PrivateKindPostpartum.load(deserializer);
      case 2: return PrivateKindMedication.load(deserializer);
      case 3: return PrivateKindSupplements.load(deserializer);
      default: throw Exception('Unknown variant index for PrivateKind: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static PrivateKind bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PrivateKind.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class PrivateKindCycle extends PrivateKind {
  const PrivateKindCycle(
  ) : super();

  static PrivateKindCycle load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PrivateKindCycle(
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

    return other is PrivateKindCycle;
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

    return fullString ?? 'PrivateKindCycle';
  }
}

@immutable
class PrivateKindPostpartum extends PrivateKind {
  const PrivateKindPostpartum(
  ) : super();

  static PrivateKindPostpartum load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PrivateKindPostpartum(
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

    return other is PrivateKindPostpartum;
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

    return fullString ?? 'PrivateKindPostpartum';
  }
}

@immutable
class PrivateKindMedication extends PrivateKind {
  const PrivateKindMedication(
  ) : super();

  static PrivateKindMedication load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PrivateKindMedication(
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

    return other is PrivateKindMedication;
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

    return fullString ?? 'PrivateKindMedication';
  }
}

@immutable
class PrivateKindSupplements extends PrivateKind {
  const PrivateKindSupplements(
  ) : super();

  static PrivateKindSupplements load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PrivateKindSupplements(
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

    return other is PrivateKindSupplements;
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

    return fullString ?? 'PrivateKindSupplements';
  }
}
