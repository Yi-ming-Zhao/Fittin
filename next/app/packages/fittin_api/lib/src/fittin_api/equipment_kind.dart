// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class EquipmentKind {
  const EquipmentKind();

  void serialize(BinarySerializer serializer);

  static EquipmentKind deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return EquipmentKindBarbell.load(deserializer);
      case 1:
        return EquipmentKindDumbbell.load(deserializer);
      case 2:
        return EquipmentKindKettlebell.load(deserializer);
      case 3:
        return EquipmentKindCable.load(deserializer);
      case 4:
        return EquipmentKindMachine.load(deserializer);
      case 5:
        return EquipmentKindBodyweight.load(deserializer);
      case 6:
        return EquipmentKindBand.load(deserializer);
      case 7:
        return EquipmentKindMixed.load(deserializer);
      default:
        throw Exception('Unknown variant index for EquipmentKind: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static EquipmentKind bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = EquipmentKind.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class EquipmentKindBarbell extends EquipmentKind {
  const EquipmentKindBarbell() : super();

  static EquipmentKindBarbell load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindBarbell();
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

    return other is EquipmentKindBarbell;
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

    return fullString ?? 'EquipmentKindBarbell';
  }
}

@immutable
class EquipmentKindDumbbell extends EquipmentKind {
  const EquipmentKindDumbbell() : super();

  static EquipmentKindDumbbell load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindDumbbell();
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

    return other is EquipmentKindDumbbell;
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

    return fullString ?? 'EquipmentKindDumbbell';
  }
}

@immutable
class EquipmentKindKettlebell extends EquipmentKind {
  const EquipmentKindKettlebell() : super();

  static EquipmentKindKettlebell load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindKettlebell();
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

    return other is EquipmentKindKettlebell;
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

    return fullString ?? 'EquipmentKindKettlebell';
  }
}

@immutable
class EquipmentKindCable extends EquipmentKind {
  const EquipmentKindCable() : super();

  static EquipmentKindCable load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindCable();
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

    return other is EquipmentKindCable;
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

    return fullString ?? 'EquipmentKindCable';
  }
}

@immutable
class EquipmentKindMachine extends EquipmentKind {
  const EquipmentKindMachine() : super();

  static EquipmentKindMachine load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindMachine();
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

    return other is EquipmentKindMachine;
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

    return fullString ?? 'EquipmentKindMachine';
  }
}

@immutable
class EquipmentKindBodyweight extends EquipmentKind {
  const EquipmentKindBodyweight() : super();

  static EquipmentKindBodyweight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindBodyweight();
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

    return other is EquipmentKindBodyweight;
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

    return fullString ?? 'EquipmentKindBodyweight';
  }
}

@immutable
class EquipmentKindBand extends EquipmentKind {
  const EquipmentKindBand() : super();

  static EquipmentKindBand load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindBand();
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

    return other is EquipmentKindBand;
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

    return fullString ?? 'EquipmentKindBand';
  }
}

@immutable
class EquipmentKindMixed extends EquipmentKind {
  const EquipmentKindMixed() : super();

  static EquipmentKindMixed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = EquipmentKindMixed();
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

    return other is EquipmentKindMixed;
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

    return fullString ?? 'EquipmentKindMixed';
  }
}
