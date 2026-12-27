// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class NoSuggestion {
  const NoSuggestion();

  void serialize(BinarySerializer serializer);

  static NoSuggestion deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return NoSuggestionNothingDone.load(deserializer);
      case 1:
        return NoSuggestionMachine.load(deserializer);
      case 2:
        return NoSuggestionNoWeight.load(deserializer);
      case 3:
        return NoSuggestionChoice.load(deserializer);
      case 4:
        return NoSuggestionTooManyReps.load(deserializer);
      case 5:
        return NoSuggestionTooLight.load(deserializer);
      default:
        throw Exception('Unknown variant index for NoSuggestion: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static NoSuggestion bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = NoSuggestion.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class NoSuggestionNothingDone extends NoSuggestion {
  const NoSuggestionNothingDone() : super();

  static NoSuggestionNothingDone load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = NoSuggestionNothingDone();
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

    return other is NoSuggestionNothingDone;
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

    return fullString ?? 'NoSuggestionNothingDone';
  }
}

@immutable
class NoSuggestionMachine extends NoSuggestion {
  const NoSuggestionMachine() : super();

  static NoSuggestionMachine load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = NoSuggestionMachine();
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

    return other is NoSuggestionMachine;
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

    return fullString ?? 'NoSuggestionMachine';
  }
}

@immutable
class NoSuggestionNoWeight extends NoSuggestion {
  const NoSuggestionNoWeight() : super();

  static NoSuggestionNoWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = NoSuggestionNoWeight();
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

    return other is NoSuggestionNoWeight;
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

    return fullString ?? 'NoSuggestionNoWeight';
  }
}

@immutable
class NoSuggestionChoice extends NoSuggestion {
  const NoSuggestionChoice() : super();

  static NoSuggestionChoice load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = NoSuggestionChoice();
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

    return other is NoSuggestionChoice;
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

    return fullString ?? 'NoSuggestionChoice';
  }
}

@immutable
class NoSuggestionTooManyReps extends NoSuggestion {
  const NoSuggestionTooManyReps() : super();

  static NoSuggestionTooManyReps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = NoSuggestionTooManyReps();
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

    return other is NoSuggestionTooManyReps;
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

    return fullString ?? 'NoSuggestionTooManyReps';
  }
}

@immutable
class NoSuggestionTooLight extends NoSuggestion {
  const NoSuggestionTooLight() : super();

  static NoSuggestionTooLight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = NoSuggestionTooLight();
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

    return other is NoSuggestionTooLight;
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

    return fullString ?? 'NoSuggestionTooLight';
  }
}
