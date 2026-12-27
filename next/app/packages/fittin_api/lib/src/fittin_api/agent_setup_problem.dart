// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class AgentSetupProblem {
  const AgentSetupProblem();

  void serialize(BinarySerializer serializer);

  static AgentSetupProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return AgentSetupProblemNoAddress.load(deserializer);
      case 1: return AgentSetupProblemAddress.load(deserializer);
      case 2: return AgentSetupProblemNotSecure.load(deserializer);
      case 3: return AgentSetupProblemNoModel.load(deserializer);
      case 4: return AgentSetupProblemModel.load(deserializer);
      case 5: return AgentSetupProblemContext.load(deserializer);
      default: throw Exception('Unknown variant index for AgentSetupProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static AgentSetupProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = AgentSetupProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class AgentSetupProblemNoAddress extends AgentSetupProblem {
  const AgentSetupProblemNoAddress(
  ) : super();

  static AgentSetupProblemNoAddress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentSetupProblemNoAddress(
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

    return other is AgentSetupProblemNoAddress;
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

    return fullString ?? 'AgentSetupProblemNoAddress';
  }
}

@immutable
class AgentSetupProblemAddress extends AgentSetupProblem {
  const AgentSetupProblemAddress(
  ) : super();

  static AgentSetupProblemAddress load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentSetupProblemAddress(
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

    return other is AgentSetupProblemAddress;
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

    return fullString ?? 'AgentSetupProblemAddress';
  }
}

@immutable
class AgentSetupProblemNotSecure extends AgentSetupProblem {
  const AgentSetupProblemNotSecure(
  ) : super();

  static AgentSetupProblemNotSecure load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentSetupProblemNotSecure(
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

    return other is AgentSetupProblemNotSecure;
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

    return fullString ?? 'AgentSetupProblemNotSecure';
  }
}

@immutable
class AgentSetupProblemNoModel extends AgentSetupProblem {
  const AgentSetupProblemNoModel(
  ) : super();

  static AgentSetupProblemNoModel load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentSetupProblemNoModel(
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

    return other is AgentSetupProblemNoModel;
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

    return fullString ?? 'AgentSetupProblemNoModel';
  }
}

@immutable
class AgentSetupProblemModel extends AgentSetupProblem {
  const AgentSetupProblemModel(
  ) : super();

  static AgentSetupProblemModel load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentSetupProblemModel(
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

    return other is AgentSetupProblemModel;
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

    return fullString ?? 'AgentSetupProblemModel';
  }
}

@immutable
class AgentSetupProblemContext extends AgentSetupProblem {
  const AgentSetupProblemContext(
  ) : super();

  static AgentSetupProblemContext load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = AgentSetupProblemContext(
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

    return other is AgentSetupProblemContext;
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

    return fullString ?? 'AgentSetupProblemContext';
  }
}
