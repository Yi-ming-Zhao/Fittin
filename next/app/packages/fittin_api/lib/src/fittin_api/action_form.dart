// ignore_for_file: type=lint, type=warning
part of 'fittin_api.dart';

abstract class ActionForm {
  const ActionForm();

  void serialize(BinarySerializer serializer);

  static ActionForm deserialize(BinaryDeserializer deserializer) {
    int index = deserializer.deserializeVariantIndex();
    switch (index) {
      case 0:
        return ActionFormAdd.load(deserializer);
      case 1:
        return ActionFormSubtract.load(deserializer);
      case 2:
        return ActionFormScale.load(deserializer);
      case 3:
        return ActionFormTakeLifted.load(deserializer);
      case 4:
        return ActionFormGoToStage.load(deserializer);
      case 5:
        return ActionFormRaiseMax.load(deserializer);
      default:
        throw Exception('Unknown variant index for ActionForm: ' + index.toString());
    }
  }

  Uint8List bincodeSerialize() {
    final serializer = BincodeSerializer();
    serialize(serializer);
    return serializer.bytes;
  }

  static ActionForm bincodeDeserialize(Uint8List input) {
    final deserializer = BincodeDeserializer(input);
    final value = ActionForm.deserialize(deserializer);
    if (deserializer.offset < input.length) {
      throw Exception('Some input bytes were not read');
    }
    return value;
  }
}

@immutable
class ActionFormAdd extends ActionForm {
  const ActionFormAdd({
    required this.weight,
  }) : super();

  static ActionFormAdd load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionFormAdd(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  ActionFormAdd copyWith({
    Weight? weight,
  }) {
    return ActionFormAdd(
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(0);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionFormAdd && weight == other.weight;
  }

  @override
  int get hashCode => weight.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'weight: $weight'
          ')';
      return true;
    }());

    return fullString ?? 'ActionFormAdd';
  }
}

@immutable
class ActionFormSubtract extends ActionForm {
  const ActionFormSubtract({
    required this.weight,
  }) : super();

  static ActionFormSubtract load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionFormSubtract(
      weight: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final Weight weight;

  ActionFormSubtract copyWith({
    Weight? weight,
  }) {
    return ActionFormSubtract(
      weight: weight ?? this.weight,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(1);
    weight.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionFormSubtract && weight == other.weight;
  }

  @override
  int get hashCode => weight.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'weight: $weight'
          ')';
      return true;
    }());

    return fullString ?? 'ActionFormSubtract';
  }
}

@immutable
class ActionFormScale extends ActionForm {
  const ActionFormScale({
    required this.percent,
  }) : super();

  static ActionFormScale load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionFormScale(
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double percent;

  ActionFormScale copyWith({
    double? percent,
  }) {
    return ActionFormScale(
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(2);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionFormScale && percent == other.percent;
  }

  @override
  int get hashCode => percent.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'percent: $percent'
          ')';
      return true;
    }());

    return fullString ?? 'ActionFormScale';
  }
}

@immutable
class ActionFormTakeLifted extends ActionForm {
  const ActionFormTakeLifted({
    required this.percent,
  }) : super();

  static ActionFormTakeLifted load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionFormTakeLifted(
      percent: deserializer.deserializeFloat64(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final double percent;

  ActionFormTakeLifted copyWith({
    double? percent,
  }) {
    return ActionFormTakeLifted(
      percent: percent ?? this.percent,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(3);
    serializer.serializeFloat64(percent);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionFormTakeLifted && percent == other.percent;
  }

  @override
  int get hashCode => percent.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'percent: $percent'
          ')';
      return true;
    }());

    return fullString ?? 'ActionFormTakeLifted';
  }
}

@immutable
class ActionFormGoToStage extends ActionForm {
  const ActionFormGoToStage({
    required this.stage,
  }) : super();

  static ActionFormGoToStage load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionFormGoToStage(
      stage: deserializer.deserializeString(),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String stage;

  ActionFormGoToStage copyWith({
    String? stage,
  }) {
    return ActionFormGoToStage(
      stage: stage ?? this.stage,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(4);
    serializer.serializeString(stage);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionFormGoToStage && stage == other.stage;
  }

  @override
  int get hashCode => stage.hashCode;

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'stage: $stage'
          ')';
      return true;
    }());

    return fullString ?? 'ActionFormGoToStage';
  }
}

@immutable
class ActionFormRaiseMax extends ActionForm {
  const ActionFormRaiseMax({
    required this.lift,
    required this.by,
  }) : super();

  static ActionFormRaiseMax load(BinaryDeserializer deserializer) {
    deserializer.increaseContainerDepth();
    final instance = ActionFormRaiseMax(
      lift: deserializer.deserializeString(),
      by: Weight.deserialize(deserializer),
    );
    deserializer.decreaseContainerDepth();
    return instance;
  }

  final String lift;
  final Weight by;

  ActionFormRaiseMax copyWith({
    String? lift,
    Weight? by,
  }) {
    return ActionFormRaiseMax(
      lift: lift ?? this.lift,
      by: by ?? this.by,
    );
  }

  void serialize(BinarySerializer serializer) {
    serializer.increaseContainerDepth();
    serializer.serializeVariantIndex(5);
    serializer.serializeString(lift);
    by.serialize(serializer);
    serializer.decreaseContainerDepth();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is ActionFormRaiseMax && lift == other.lift && by == other.by;
  }

  @override
  int get hashCode => Object.hash(
        lift,
        by,
      );

  @override
  String toString() {
    String? fullString;

    assert(() {
      fullString = '$runtimeType('
          'lift: $lift, '
          'by: $by'
          ')';
      return true;
    }());

    return fullString ?? 'ActionFormRaiseMax';
  }
}
