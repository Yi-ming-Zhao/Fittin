// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class CodeProblem {
  const CodeProblem();

  void serialize(BinarySerializer serializer);

  static CodeProblem deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return CodeProblemNotACode.load(deserializer);
      case 1:
        return CodeProblemTooLarge.load(deserializer);
      case 2:
        return CodeProblemNewer.load(deserializer);
      case 3:
        return CodeProblemBadProgram.load(deserializer);
      default:
        throw Exception('Unknown variant index for CodeProblem: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static CodeProblem bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = CodeProblem.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class CodeProblemNotACode extends CodeProblem {
  const CodeProblemNotACode() : super();

  static CodeProblemNotACode load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CodeProblemNotACode();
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

    return other is CodeProblemNotACode;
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

    return fullString ?? 'CodeProblemNotACode';
  }
}

@immutable
class CodeProblemTooLarge extends CodeProblem {
  const CodeProblemTooLarge() : super();

  static CodeProblemTooLarge load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CodeProblemTooLarge();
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

    return other is CodeProblemTooLarge;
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

    return fullString ?? 'CodeProblemTooLarge';
  }
}

@immutable
class CodeProblemNewer extends CodeProblem {
  const CodeProblemNewer() : super();

  static CodeProblemNewer load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CodeProblemNewer();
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

    return other is CodeProblemNewer;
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

    return fullString ?? 'CodeProblemNewer';
  }
}

@immutable
class CodeProblemBadProgram extends CodeProblem {
  const CodeProblemBadProgram() : super();

  static CodeProblemBadProgram load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = CodeProblemBadProgram();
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

    return other is CodeProblemBadProgram;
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

    return fullString ?? 'CodeProblemBadProgram';
  }
}
