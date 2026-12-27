// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class LoadMeaning {
  const LoadMeaning();

  void serialize(BinarySerializer serializer);

  static LoadMeaning deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return LoadMeaningTotalExternal.load(deserializer);
      case 1:
        return LoadMeaningPerDumbbell.load(deserializer);
      case 2:
        return LoadMeaningCableStack.load(deserializer);
      case 3:
        return LoadMeaningMachineStack.load(deserializer);
      case 4:
        return LoadMeaningBodyweight.load(deserializer);
      case 5:
        return LoadMeaningBodyweightPlusExternal.load(deserializer);
      case 6:
        return LoadMeaningBandResistance.load(deserializer);
      default:
        throw Exception('Unknown variant index for LoadMeaning: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static LoadMeaning bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = LoadMeaning.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class LoadMeaningTotalExternal extends LoadMeaning {
  const LoadMeaningTotalExternal() : super();

  static LoadMeaningTotalExternal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadMeaningTotalExternal();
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

    return other is LoadMeaningTotalExternal;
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

    return fullString ?? 'LoadMeaningTotalExternal';
  }
}

@immutable
class LoadMeaningPerDumbbell extends LoadMeaning {
  const LoadMeaningPerDumbbell() : super();

  static LoadMeaningPerDumbbell load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadMeaningPerDumbbell();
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

    return other is LoadMeaningPerDumbbell;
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

    return fullString ?? 'LoadMeaningPerDumbbell';
  }
}

@immutable
class LoadMeaningCableStack extends LoadMeaning {
  const LoadMeaningCableStack() : super();

  static LoadMeaningCableStack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadMeaningCableStack();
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

    return other is LoadMeaningCableStack;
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

    return fullString ?? 'LoadMeaningCableStack';
  }
}

@immutable
class LoadMeaningMachineStack extends LoadMeaning {
  const LoadMeaningMachineStack() : super();

  static LoadMeaningMachineStack load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadMeaningMachineStack();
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

    return other is LoadMeaningMachineStack;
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

    return fullString ?? 'LoadMeaningMachineStack';
  }
}

@immutable
class LoadMeaningBodyweight extends LoadMeaning {
  const LoadMeaningBodyweight() : super();

  static LoadMeaningBodyweight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadMeaningBodyweight();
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

    return other is LoadMeaningBodyweight;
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

    return fullString ?? 'LoadMeaningBodyweight';
  }
}

@immutable
class LoadMeaningBodyweightPlusExternal extends LoadMeaning {
  const LoadMeaningBodyweightPlusExternal() : super();

  static LoadMeaningBodyweightPlusExternal load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadMeaningBodyweightPlusExternal();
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

    return other is LoadMeaningBodyweightPlusExternal;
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

    return fullString ?? 'LoadMeaningBodyweightPlusExternal';
  }
}

@immutable
class LoadMeaningBandResistance extends LoadMeaning {
  const LoadMeaningBandResistance() : super();

  static LoadMeaningBandResistance load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = LoadMeaningBandResistance();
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

    return other is LoadMeaningBandResistance;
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

    return fullString ?? 'LoadMeaningBandResistance';
  }
}
