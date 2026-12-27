// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class PatternForm {
  const PatternForm();

  void serialize(BinarySerializer serializer);

  static PatternForm deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0: return PatternFormChoose.load(deserializer);
      case 1: return PatternFormOfMax.load(deserializer);
      case 2: return PatternFormStay.load(deserializer);
      case 3: return PatternFormAddWeight.load(deserializer);
      case 4: return PatternFormRepsFirst.load(deserializer);
      case 5: return PatternFormByRpe.load(deserializer);
      case 6: return PatternFormSteps.load(deserializer);
      default: throw Exception('Unknown variant index for PatternForm: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
      final serializer = BincodeSerializer();
      serialize(serializer);
      return serializer.bytes;
  }

  static PatternForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = PatternForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}


@immutable
class PatternFormChoose extends PatternForm {
  const PatternFormChoose(
  ) : super();

  static PatternFormChoose load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PatternFormChoose(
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

    return other is PatternFormChoose;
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

    return fullString ?? 'PatternFormChoose';
  }
}

@immutable
class PatternFormOfMax extends PatternForm {
  const PatternFormOfMax({
    this.raise,
  }) : super();

  static PatternFormOfMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PatternFormOfMax(
      raise: TraitHelpers.deserializeOptionWeight(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight? raise;

  PatternFormOfMax copyWith({
    Weight? Function()? raise,
  }) {
    return PatternFormOfMax(
      raise: raise == null ? this.raise : raise(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    TraitHelpers.serializeOptionWeight(raise, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PatternFormOfMax
      && raise == other.raise;
  }

  @override
  int get hashCode => raise.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'raise: $raise'
        ')';
      return true;
    }());

    return fullString ?? 'PatternFormOfMax';
  }
}

@immutable
class PatternFormStay extends PatternForm {
  const PatternFormStay(
  ) : super();

  static PatternFormStay load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PatternFormStay(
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

    return other is PatternFormStay;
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

    return fullString ?? 'PatternFormStay';
  }
}

@immutable
class PatternFormAddWeight extends PatternForm {
  const PatternFormAddWeight({
    required this.add,
    this.back,
  }) : super();

  static PatternFormAddWeight load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PatternFormAddWeight(
      add: Weight.deserialize(deserializer),
      back: TraitHelpers.deserializeOptionStepBackForm(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight add;
  final StepBackForm? back;

  PatternFormAddWeight copyWith({
    Weight? add,
    StepBackForm? Function()? back,
  }) {
    return PatternFormAddWeight(
      add: add ?? this.add,
      back: back == null ? this.back : back(),
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    add.serialize(serializer);
    TraitHelpers.serializeOptionStepBackForm(back, serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PatternFormAddWeight
      && add == other.add
      && back == other.back;
  }

  @override
  int get hashCode => Object.hash(
        add,
        back,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'add: $add, '
        'back: $back'
        ')';
      return true;
    }());

    return fullString ?? 'PatternFormAddWeight';
  }
}

@immutable
class PatternFormRepsFirst extends PatternForm {
  const PatternFormRepsFirst({
    required this.add,
  }) : super();

  static PatternFormRepsFirst load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PatternFormRepsFirst(
      add: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight add;

  PatternFormRepsFirst copyWith({
    Weight? add,
  }) {
    return PatternFormRepsFirst(
      add: add ?? this.add,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    add.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PatternFormRepsFirst
      && add == other.add;
  }

  @override
  int get hashCode => add.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'add: $add'
        ')';
      return true;
    }());

    return fullString ?? 'PatternFormRepsFirst';
  }
}

@immutable
class PatternFormByRpe extends PatternForm {
  const PatternFormByRpe({
    required this.add,
  }) : super();

  static PatternFormByRpe load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PatternFormByRpe(
      add: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight add;

  PatternFormByRpe copyWith({
    Weight? add,
  }) {
    return PatternFormByRpe(
      add: add ?? this.add,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    add.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PatternFormByRpe
      && add == other.add;
  }

  @override
  int get hashCode => add.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'add: $add'
        ')';
      return true;
    }());

    return fullString ?? 'PatternFormByRpe';
  }
}

@immutable
class PatternFormSteps extends PatternForm {
  const PatternFormSteps({
    required this.add,
    required this.lessPercent,
  }) : super();

  static PatternFormSteps load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = PatternFormSteps(
      add: Weight.deserialize(deserializer),
      lessPercent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight add;
  final double lessPercent;

  PatternFormSteps copyWith({
    Weight? add,
    double? lessPercent,
  }) {
    return PatternFormSteps(
      add: add ?? this.add,
      lessPercent: lessPercent ?? this.lessPercent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(6);
    add.serialize(serializer);
    serializer.serializeFloat64(lessPercent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PatternFormSteps
      && add == other.add
      && lessPercent == other.lessPercent;
  }

  @override
  int get hashCode => Object.hash(
        add,
        lessPercent,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
        'add: $add, '
        'lessPercent: $lessPercent'
        ')';
      return true;
    }());

    return fullString ?? 'PatternFormSteps';
  }
}
