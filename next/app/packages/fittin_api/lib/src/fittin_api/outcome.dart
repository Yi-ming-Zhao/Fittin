// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class Outcome {
  const Outcome();

  void serialize(BinarySerializer serializer);

  static Outcome deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return OutcomeMissed.load(deserializer);
      case 1: return OutcomeFailed.load(deserializer);
      case 2: return OutcomeAssisted.load(deserializer);
      case 3: return OutcomePartial.load(deserializer);
      default: throw Exception('Unknown variant index for Outcome: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static Outcome bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = Outcome.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class OutcomeMissed extends Outcome {
  const OutcomeMissed(
  ) : super();

  static OutcomeMissed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = OutcomeMissed(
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

    return other is OutcomeMissed;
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

    return fullString ?? 'OutcomeMissed';
  }
}

@immutable
class OutcomeFailed extends Outcome {
  const OutcomeFailed(
  ) : super();

  static OutcomeFailed load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = OutcomeFailed(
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

    return other is OutcomeFailed;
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

    return fullString ?? 'OutcomeFailed';
  }
}

@immutable
class OutcomeAssisted extends Outcome {
  const OutcomeAssisted(
  ) : super();

  static OutcomeAssisted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = OutcomeAssisted(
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

    return other is OutcomeAssisted;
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

    return fullString ?? 'OutcomeAssisted';
  }
}

@immutable
class OutcomePartial extends Outcome {
  const OutcomePartial(
  ) : super();

  static OutcomePartial load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = OutcomePartial(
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

    return other is OutcomePartial;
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

    return fullString ?? 'OutcomePartial';
  }
}
