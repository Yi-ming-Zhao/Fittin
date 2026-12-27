// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class TextFault {
  const TextFault();

  void serialize(BinarySerializer serializer);

  static TextFault deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return TextFaultEmpty.load(deserializer);
      case 1: return TextFaultNoExercise.load(deserializer);
      case 2: return TextFaultUnknownExercise.load(deserializer);
      case 3: return TextFaultNotSetsByReps.load(deserializer);
      case 4: return TextFaultNotReps.load(deserializer);
      case 5: return TextFaultNotALoad.load(deserializer);
      case 6: return TextFaultNotAnRpe.load(deserializer);
      case 7: return TextFaultOneTooMany.load(deserializer);
      case 8: return TextFaultNotADrop.load(deserializer);
      case 9: return TextFaultGroup.load(deserializer);
      default: throw Exception('Unknown variant index for TextFault: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static TextFault bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = TextFault.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class TextFaultEmpty extends TextFault {
  const TextFaultEmpty(
  ) : super();

  static TextFaultEmpty load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultEmpty(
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

    return other is TextFaultEmpty;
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

    return fullString ?? 'TextFaultEmpty';
  }
}

@immutable
class TextFaultNoExercise extends TextFault {
  const TextFaultNoExercise(
  ) : super();

  static TextFaultNoExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultNoExercise(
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

    return other is TextFaultNoExercise;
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

    return fullString ?? 'TextFaultNoExercise';
  }
}

@immutable
class TextFaultUnknownExercise extends TextFault {
  const TextFaultUnknownExercise({
    required this.name,
  }) : super();

  static TextFaultUnknownExercise load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultUnknownExercise(
      name: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String name;

  TextFaultUnknownExercise copyWith({
    String? name,
  }) {
    return TextFaultUnknownExercise(
      name: name ?? this.name,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeString(name);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultUnknownExercise
      && name == other.name;
  }

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'name: $name'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultUnknownExercise';
  }
}

@immutable
class TextFaultNotSetsByReps extends TextFault {
  const TextFaultNotSetsByReps({
    required this.word,
  }) : super();

  static TextFaultNotSetsByReps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultNotSetsByReps(
      word: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String word;

  TextFaultNotSetsByReps copyWith({
    String? word,
  }) {
    return TextFaultNotSetsByReps(
      word: word ?? this.word,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeString(word);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultNotSetsByReps
      && word == other.word;
  }

  @override
  int get hashCode => word.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'word: $word'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultNotSetsByReps';
  }
}

@immutable
class TextFaultNotReps extends TextFault {
  const TextFaultNotReps({
    required this.word,
  }) : super();

  static TextFaultNotReps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultNotReps(
      word: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String word;

  TextFaultNotReps copyWith({
    String? word,
  }) {
    return TextFaultNotReps(
      word: word ?? this.word,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(word);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultNotReps
      && word == other.word;
  }

  @override
  int get hashCode => word.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'word: $word'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultNotReps';
  }
}

@immutable
class TextFaultNotALoad extends TextFault {
  const TextFaultNotALoad({
    required this.word,
  }) : super();

  static TextFaultNotALoad load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultNotALoad(
      word: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String word;

  TextFaultNotALoad copyWith({
    String? word,
  }) {
    return TextFaultNotALoad(
      word: word ?? this.word,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(word);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultNotALoad
      && word == other.word;
  }

  @override
  int get hashCode => word.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'word: $word'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultNotALoad';
  }
}

@immutable
class TextFaultNotAnRpe extends TextFault {
  const TextFaultNotAnRpe({
    required this.word,
  }) : super();

  static TextFaultNotAnRpe load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultNotAnRpe(
      word: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String word;

  TextFaultNotAnRpe copyWith({
    String? word,
  }) {
    return TextFaultNotAnRpe(
      word: word ?? this.word,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    serializer.serializeString(word);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultNotAnRpe
      && word == other.word;
  }

  @override
  int get hashCode => word.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'word: $word'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultNotAnRpe';
  }
}

@immutable
class TextFaultOneTooMany extends TextFault {
  const TextFaultOneTooMany({
    required this.word,
  }) : super();

  static TextFaultOneTooMany load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultOneTooMany(
      word: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String word;

  TextFaultOneTooMany copyWith({
    String? word,
  }) {
    return TextFaultOneTooMany(
      word: word ?? this.word,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(7);
    serializer.serializeString(word);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultOneTooMany
      && word == other.word;
  }

  @override
  int get hashCode => word.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'word: $word'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultOneTooMany';
  }
}

@immutable
class TextFaultNotADrop extends TextFault {
  const TextFaultNotADrop({
    required this.word,
  }) : super();

  static TextFaultNotADrop load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultNotADrop(
      word: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String word;

  TextFaultNotADrop copyWith({
    String? word,
  }) {
    return TextFaultNotADrop(
      word: word ?? this.word,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(8);
    serializer.serializeString(word);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultNotADrop
      && word == other.word;
  }

  @override
  int get hashCode => word.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'word: $word'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultNotADrop';
  }
}

@immutable
class TextFaultGroup extends TextFault {
  const TextFaultGroup({
    required this.problem,
  }) : super();

  static TextFaultGroup load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = TextFaultGroup(
      problem: ProgramFault.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final ProgramFault problem;

  TextFaultGroup copyWith({
    ProgramFault? problem,
  }) {
    return TextFaultGroup(
      problem: problem ?? this.problem,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(9);
    problem.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is TextFaultGroup
      && problem == other.problem;
  }

  @override
  int get hashCode => problem.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'problem: $problem'
        ')';
      return true;
    }());

    return fullString ?? 'TextFaultGroup';
  }
}
