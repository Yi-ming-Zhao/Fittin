// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class RecordingPhase {
  const RecordingPhase();

  void serialize(BinarySerializer serializer);

  static RecordingPhase deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return RecordingPhaseRecording.load(deserializer);
      case 1: return RecordingPhaseAutoPaused.load(deserializer);
      case 2: return RecordingPhasePaused.load(deserializer);
      case 3: return RecordingPhaseInterrupted.load(deserializer);
      case 4: return RecordingPhaseFinished.load(deserializer);
      default: throw Exception('Unknown variant index for RecordingPhase: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static RecordingPhase bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = RecordingPhase.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class RecordingPhaseRecording extends RecordingPhase {
  const RecordingPhaseRecording(
  ) : super();

  static RecordingPhaseRecording load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingPhaseRecording(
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

    return other is RecordingPhaseRecording;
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

    return fullString ?? 'RecordingPhaseRecording';
  }
}

@immutable
class RecordingPhaseAutoPaused extends RecordingPhase {
  const RecordingPhaseAutoPaused(
  ) : super();

  static RecordingPhaseAutoPaused load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingPhaseAutoPaused(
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

    return other is RecordingPhaseAutoPaused;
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

    return fullString ?? 'RecordingPhaseAutoPaused';
  }
}

@immutable
class RecordingPhasePaused extends RecordingPhase {
  const RecordingPhasePaused(
  ) : super();

  static RecordingPhasePaused load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingPhasePaused(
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

    return other is RecordingPhasePaused;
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

    return fullString ?? 'RecordingPhasePaused';
  }
}

@immutable
class RecordingPhaseInterrupted extends RecordingPhase {
  const RecordingPhaseInterrupted(
  ) : super();

  static RecordingPhaseInterrupted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingPhaseInterrupted(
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

    return other is RecordingPhaseInterrupted;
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

    return fullString ?? 'RecordingPhaseInterrupted';
  }
}

@immutable
class RecordingPhaseFinished extends RecordingPhase {
  const RecordingPhaseFinished(
  ) : super();

  static RecordingPhaseFinished load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = RecordingPhaseFinished(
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

    return other is RecordingPhaseFinished;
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

    return fullString ?? 'RecordingPhaseFinished';
  }
}
