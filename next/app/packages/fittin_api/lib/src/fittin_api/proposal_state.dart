// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ProposalState {
  const ProposalState();

  void serialize(BinarySerializer serializer);

  static ProposalState deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return ProposalStateWaiting.load(deserializer);
      case 1: return ProposalStateConfirmed.load(deserializer);
      case 2: return ProposalStateRejected.load(deserializer);
      case 3: return ProposalStateOutdated.load(deserializer);
      case 4: return ProposalStateUndone.load(deserializer);
      default: throw Exception('Unknown variant index for ProposalState: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static ProposalState bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ProposalState.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class ProposalStateWaiting extends ProposalState {
  const ProposalStateWaiting(
  ) : super();

  static ProposalStateWaiting load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProposalStateWaiting(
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

    return other is ProposalStateWaiting;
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

    return fullString ?? 'ProposalStateWaiting';
  }
}

@immutable
class ProposalStateConfirmed extends ProposalState {
  const ProposalStateConfirmed(
  ) : super();

  static ProposalStateConfirmed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProposalStateConfirmed(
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

    return other is ProposalStateConfirmed;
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

    return fullString ?? 'ProposalStateConfirmed';
  }
}

@immutable
class ProposalStateRejected extends ProposalState {
  const ProposalStateRejected(
  ) : super();

  static ProposalStateRejected load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProposalStateRejected(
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

    return other is ProposalStateRejected;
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

    return fullString ?? 'ProposalStateRejected';
  }
}

@immutable
class ProposalStateOutdated extends ProposalState {
  const ProposalStateOutdated(
  ) : super();

  static ProposalStateOutdated load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProposalStateOutdated(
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

    return other is ProposalStateOutdated;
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

    return fullString ?? 'ProposalStateOutdated';
  }
}

@immutable
class ProposalStateUndone extends ProposalState {
  const ProposalStateUndone(
  ) : super();

  static ProposalStateUndone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ProposalStateUndone(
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

    return other is ProposalStateUndone;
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

    return fullString ?? 'ProposalStateUndone';
  }
}
